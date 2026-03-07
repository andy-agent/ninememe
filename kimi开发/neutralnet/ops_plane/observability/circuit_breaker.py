"""
NeutralNet Iron Dome - Three-Level Circuit Breaker
三级熔断: Level1=Throttle+Notify, Level2=Reset+Freeze, Level3=Isolate+Ban
"""

from typing import Dict, Any, Optional, Callable
from dataclasses import dataclass, field
from datetime import datetime, timedelta
from enum import Enum
import asyncio
import structlog
from control_plane.error_codes import NNException, NNErrorCode

logger = structlog.get_logger()

class CircuitLevel(Enum):
    """熔断级别"""
    HEALTHY = "healthy"
    LEVEL1 = "level1"  # Throttle + Notify
    LEVEL2 = "level2"  # Reset + Freeze
    LEVEL3 = "level3"  # Isolate + Ban

class MetricType(Enum):
    """监控指标类型"""
    ERROR_RATE = "error_rate"
    LATENCY_P95 = "latency_p95"
    REQUEST_RATE = "request_rate"

@dataclass
class ThresholdConfig:
    """阈值配置"""
    error_rate_l1: float = 0.05  # 5%错误率触发L1
    error_rate_l2: float = 0.15  # 15%错误率触发L2
    error_rate_l3: float = 0.30  # 30%错误率触发L3
    latency_p95_l1_ms: int = 500
    latency_p95_l2_ms: int = 1000
    latency_p95_l3_ms: int = 2000
    request_rate_l1: int = 1000
    request_rate_l2: int = 2000
    request_rate_l3: int = 5000

@dataclass
class CircuitState:
    """熔断状态"""
    level: CircuitLevel
    entered_at: datetime
    triggered_by: MetricType
    threshold_value: float
    current_value: float
    metadata: Dict[str, Any] = field(default_factory=dict)

class CircuitBreaker:
    """熔断器"""

    def __init__(
        self,
        name: str,
        config: ThresholdConfig,
        on_state_change: Optional[Callable] = None
    ):
        self.name = name
        self.config = config
        self.on_state_change = on_state_change
        self._state = CircuitState(
            level=CircuitLevel.HEALTHY,
            entered_at=datetime.utcnow(),
            triggered_by=MetricType.ERROR_RATE,
            threshold_value=0.0,
            current_value=0.0
        )
        self._metrics = {
            MetricType.ERROR_RATE: [],
            MetricType.LATENCY_P95: [],
            MetricType.REQUEST_RATE: []
        }
        self._lock = asyncio.Lock()

    async def record_request(
        self, 
        latency_ms: int, 
        success: bool,
        metadata: Dict[str, Any] = None
    ):
        """记录请求指标"""
        async with self._lock:
            self._metrics[MetricType.REQUEST_RATE].append(datetime.utcnow())
            self._metrics[MetricType.LATENCY_P95].append(latency_ms)
            if not success:
                self._metrics[MetricType.ERROR_RATE].append(datetime.utcnow())

            # 清理过期数据(5分钟窗口)
            self._cleanup_old_metrics()

            # 检查熔断
            await self._check_circuit()

    def _cleanup_old_metrics(self):
        """清理过期指标"""
        cutoff = datetime.utcnow() - timedelta(minutes=5)
        for metric_type in self._metrics:
            self._metrics[metric_type] = [
                m for m in self._metrics[metric_type]
                if (isinstance(m, datetime) and m > cutoff) or
                   (isinstance(m, (int, float)) and True)  # 保留延迟数据
            ][-1000:]  # 最多保留1000条

    async def _check_circuit(self):
        """检查熔断条件"""
        # 计算当前指标
        error_rate = self._calculate_error_rate()
        latency_p95 = self._calculate_latency_p95()
        request_rate = self._calculate_request_rate()

        new_level = self._determine_level(error_rate, latency_p95, request_rate)

        if new_level != self._state.level:
            old_level = self._state.level

            # 确定触发原因
            triggered_by = self._determine_trigger(error_rate, latency_p95, request_rate)
            threshold_value = self._get_threshold_for_level(triggered_by, new_level)
            current_value = {
                MetricType.ERROR_RATE: error_rate,
                MetricType.LATENCY_P95: latency_p95,
                MetricType.REQUEST_RATE: request_rate
            }[triggered_by]

            self._state = CircuitState(
                level=new_level,
                entered_at=datetime.utcnow(),
                triggered_by=triggered_by,
                threshold_value=threshold_value,
                current_value=current_value
            )

            logger.warning(
                "circuit_state_changed",
                name=self.name,
                old_level=old_level.value,
                new_level=new_level.value,
                triggered_by=triggered_by.value
            )

            if self.on_state_change:
                await self.on_state_change(self.name, old_level, new_level)

    def _calculate_error_rate(self) -> float:
        """计算错误率"""
        total = len(self._metrics[MetricType.REQUEST_RATE])
        errors = len(self._metrics[MetricType.ERROR_RATE])
        return errors / total if total > 0 else 0.0

    def _calculate_latency_p95(self) -> int:
        """计算P95延迟"""
        latencies = sorted(self._metrics[MetricType.LATENCY_P95])
        if not latencies:
            return 0
        idx = int(len(latencies) * 0.95)
        return latencies[min(idx, len(latencies) - 1)]

    def _calculate_request_rate(self) -> int:
        """计算请求率(每分钟)"""
        cutoff = datetime.utcnow() - timedelta(minutes=1)
        recent = [m for m in self._metrics[MetricType.REQUEST_RATE] if m > cutoff]
        return len(recent)

    def _determine_level(self, error_rate: float, latency_p95: int, request_rate: int) -> CircuitLevel:
        """确定熔断级别"""
        if (error_rate >= self.config.error_rate_l3 or 
            latency_p95 >= self.config.latency_p95_l3_ms or
            request_rate >= self.config.request_rate_l3):
            return CircuitLevel.LEVEL3

        if (error_rate >= self.config.error_rate_l2 or 
            latency_p95 >= self.config.latency_p95_l2_ms or
            request_rate >= self.config.request_rate_l2):
            return CircuitLevel.LEVEL2

        if (error_rate >= self.config.error_rate_l1 or 
            latency_p95 >= self.config.latency_p95_l1_ms or
            request_rate >= self.config.request_rate_l1):
            return CircuitLevel.LEVEL1

        return CircuitLevel.HEALTHY

    def _determine_trigger(self, error_rate: float, latency_p95: int, request_rate: int) -> MetricType:
        """确定触发指标"""
        if error_rate >= self.config.error_rate_l1:
            return MetricType.ERROR_RATE
        if latency_p95 >= self.config.latency_p95_l1_ms:
            return MetricType.LATENCY_P95
        return MetricType.REQUEST_RATE

    def _get_threshold_for_level(self, metric: MetricType, level: CircuitLevel) -> float:
        """获取级别阈值"""
        thresholds = {
            (MetricType.ERROR_RATE, CircuitLevel.LEVEL1): self.config.error_rate_l1,
            (MetricType.ERROR_RATE, CircuitLevel.LEVEL2): self.config.error_rate_l2,
            (MetricType.ERROR_RATE, CircuitLevel.LEVEL3): self.config.error_rate_l3,
            (MetricType.LATENCY_P95, CircuitLevel.LEVEL1): self.config.latency_p95_l1_ms,
            (MetricType.LATENCY_P95, CircuitLevel.LEVEL2): self.config.latency_p95_l2_ms,
            (MetricType.LATENCY_P95, CircuitLevel.LEVEL3): self.config.latency_p95_l3_ms,
            (MetricType.REQUEST_RATE, CircuitLevel.LEVEL1): self.config.request_rate_l1,
            (MetricType.REQUEST_RATE, CircuitLevel.LEVEL2): self.config.request_rate_l2,
            (MetricType.REQUEST_RATE, CircuitLevel.LEVEL3): self.config.request_rate_l3,
        }
        return thresholds.get((metric, level), 0.0)

    async def allow_request(self) -> bool:
        """检查是否允许请求"""
        async with self._lock:
            if self._state.level == CircuitLevel.LEVEL3:
                return False
            if self._state.level == CircuitLevel.LEVEL2:
                # L2: 50%限流
                import random
                return random.random() > 0.5
            if self._state.level == CircuitLevel.LEVEL1:
                # L1: 20%限流
                import random
                return random.random() > 0.2
            return True

    async def reset(self):
        """手动重置熔断器"""
        async with self._lock:
            old_level = self._state.level
            self._state = CircuitState(
                level=CircuitLevel.HEALTHY,
                entered_at=datetime.utcnow(),
                triggered_by=MetricType.ERROR_RATE,
                threshold_value=0.0,
                current_value=0.0
            )
            self._metrics = {
                MetricType.ERROR_RATE: [],
                MetricType.LATENCY_P95: [],
                MetricType.REQUEST_RATE: []
            }

            logger.info("circuit_reset", name=self.name, old_level=old_level.value)

    def get_state(self) -> CircuitState:
        """获取当前状态"""
        return self._state
