"""
NeutralNet SLA Calculator
SLA计算: 可用性、延迟、申诉成功率、恢复时长、争议率
"""

from typing import List, Dict, Optional
from dataclasses import dataclass
from datetime import datetime, timedelta
import math
import structlog

logger = structlog.get_logger()

@dataclass
class SLAMetrics:
    """SLA指标"""
    availability: float  # 可用性 (0-1)
    p95_latency_ms: int  # P95延迟
    appeal_success_rate: float  # 申诉成功率
    avg_recovery_time_minutes: float  # 平均恢复时长
    dispute_rate: float  # 争议率

@dataclass
class SLAPenalty:
    """SLA惩罚"""
    downgrade_tier: bool = False
    deduct_reputation: float = 0.0
    forfeit_stake_nc: float = 0.0
    rate_limit_rps: Optional[float] = None

class SLACalculator:
    """SLA计算器"""

    def __init__(
        self,
        availability_threshold: float = 0.99,
        latency_threshold_ms: int = 200,
        appeal_success_threshold: float = 0.95,
        recovery_time_threshold_min: int = 15,
        dispute_rate_threshold: float = 0.05
    ):
        self.availability_threshold = availability_threshold
        self.latency_threshold_ms = latency_threshold_ms
        self.appeal_success_threshold = appeal_success_threshold
        self.recovery_time_threshold_min = recovery_time_threshold_min
        self.dispute_rate_threshold = dispute_rate_threshold

    def calculate_sla(
        self,
        total_requests: int,
        failed_requests: int,
        latencies: List[int],
        appeals_total: int,
        appeals_successful: int,
        recovery_times: List[float],
        disputes: int
    ) -> SLAMetrics:
        """计算SLA指标"""
        # 可用性
        availability = 1 - (failed_requests / total_requests) if total_requests > 0 else 1.0

        # P95延迟
        p95_latency = self._calculate_p95(latencies) if latencies else 0

        # 申诉成功率
        appeal_success = appeals_successful / appeals_total if appeals_total > 0 else 1.0

        # 平均恢复时长
        avg_recovery = sum(recovery_times) / len(recovery_times) if recovery_times else 0

        # 争议率
        dispute_rate = disputes / total_requests if total_requests > 0 else 0.0

        return SLAMetrics(
            availability=round(availability, 4),
            p95_latency_ms=p95_latency,
            appeal_success_rate=round(appeal_success, 4),
            avg_recovery_time_minutes=round(avg_recovery, 2),
            dispute_rate=round(dispute_rate, 4)
        )

    def _calculate_p95(self, values: List[int]) -> int:
        """计算P95"""
        sorted_values = sorted(values)
        idx = max(0, math.ceil(len(sorted_values) * 0.95) - 1)
        return sorted_values[min(idx, len(sorted_values) - 1)]

    def calculate_penalty(self, metrics: SLAMetrics) -> SLAPenalty:
        """计算惩罚"""
        penalty = SLAPenalty()

        # 可用性违约
        if metrics.availability < self.availability_threshold:
            penalty.downgrade_tier = True
            penalty.deduct_reputation += 0.1
            logger.warning("sla_violation_availability", availability=metrics.availability)

        # 延迟违约
        if metrics.p95_latency_ms > self.latency_threshold_ms:
            penalty.deduct_reputation += 0.05
            logger.warning("sla_violation_latency", latency=metrics.p95_latency_ms)

        # 申诉成功率违约
        if metrics.appeal_success_rate < self.appeal_success_threshold:
            penalty.deduct_reputation += 0.1
            logger.warning("sla_violation_appeal", success_rate=metrics.appeal_success_rate)

        # 恢复时长违约
        if metrics.avg_recovery_time_minutes > self.recovery_time_threshold_min:
            penalty.forfeit_stake_nc = 100.0
            logger.warning("sla_violation_recovery", recovery_time=metrics.avg_recovery_time_minutes)

        # 争议率违约
        if metrics.dispute_rate > self.dispute_rate_threshold:
            penalty.rate_limit_rps = 10.0
            logger.warning("sla_violation_dispute", dispute_rate=metrics.dispute_rate)

        return penalty

    def generate_report(
        self,
        host_id: str,
        metrics: SLAMetrics,
        penalty: SLAPenalty
    ) -> Dict:
        """生成SLA报告"""
        return {
            "host_id": host_id,
            "generated_at": datetime.utcnow().isoformat(),
            "period": "weekly",
            "metrics": {
                "availability": metrics.availability,
                "p95_latency_ms": metrics.p95_latency_ms,
                "appeal_success_rate": metrics.appeal_success_rate,
                "avg_recovery_time_minutes": metrics.avg_recovery_time_minutes,
                "dispute_rate": metrics.dispute_rate
            },
            "penalty": {
                "downgrade_tier": penalty.downgrade_tier,
                "deduct_reputation": penalty.deduct_reputation,
                "forfeit_stake_nc": penalty.forfeit_stake_nc,
                "rate_limit_rps": penalty.rate_limit_rps
            },
            "compliance": {
                "availability": metrics.availability >= self.availability_threshold,
                "latency": metrics.p95_latency_ms <= self.latency_threshold_ms,
                "appeal_success": metrics.appeal_success_rate >= self.appeal_success_threshold,
                "recovery_time": metrics.avg_recovery_time_minutes <= self.recovery_time_threshold_min,
                "dispute_rate": metrics.dispute_rate <= self.dispute_rate_threshold
            }
        }
