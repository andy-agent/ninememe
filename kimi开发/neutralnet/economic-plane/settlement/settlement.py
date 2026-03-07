"""
NeutralNet Settlement Engine
结算引擎: 日度净额结算、分账规则
"""

from typing import List, Dict, Optional
from dataclasses import dataclass
from datetime import datetime, timedelta
from enum import Enum
import asyncio
import structlog
from control_plane.models import LedgerEntry, LedgerEntryStatus
from economic_plane.ledger.ledger import Ledger

logger = structlog.get_logger()

class SettlementPeriod(Enum):
    """结算周期"""
    DAILY = "daily"
    WEEKLY = "weekly"
    MONTHLY = "monthly"

@dataclass
class SettlementResult:
    """结算结果"""
    settlement_id: str
    period_start: datetime
    period_end: datetime
    total_amount_nc: float
    host_payouts: Dict[str, float]
    platform_revenue_nc: float
    risk_pool_contribution_nc: float
    status: str

@dataclass
class SplitConfig:
    """分账配置"""
    host_ratio: float = 0.80
    platform_ratio: float = 0.05
    risk_pool_ratio: float = 0.15

class SettlementEngine:
    """结算引擎"""

    def __init__(
        self, 
        ledger: Ledger,
        split_config: SplitConfig = None
    ):
        self.ledger = ledger
        self.split_config = split_config or SplitConfig()
        self._settlements: Dict[str, SettlementResult] = {}

    async def run_settlement(
        self,
        period_start: datetime,
        period_end: datetime
    ) -> SettlementResult:
        """执行结算"""
        import uuid

        settlement_id = str(uuid.uuid4())

        # 1. 收集待结算条目
        entries = await self._collect_pending_entries(period_start, period_end)

        # 2. 计算总额
        total_amount = sum(e.amount_nc for e in entries)

        # 3. 执行分账
        host_payouts = await self._calculate_host_payouts(entries)
        platform_revenue = total_amount * self.split_config.platform_ratio
        risk_pool_contribution = total_amount * self.split_config.risk_pool_ratio

        # 4. 更新条目状态
        for entry in entries:
            await self.ledger.settle_entry(entry.id)
            await self.ledger.split_settlement(
                entry.id,
                self.split_config.host_ratio,
                self.split_config.platform_ratio,
                self.split_config.risk_pool_ratio
            )

        # 5. 创建结算记录
        result = SettlementResult(
            settlement_id=settlement_id,
            period_start=period_start,
            period_end=period_end,
            total_amount_nc=total_amount,
            host_payouts=host_payouts,
            platform_revenue_nc=platform_revenue,
            risk_pool_contribution_nc=risk_pool_contribution,
            status="completed"
        )

        self._settlements[settlement_id] = result

        logger.info(
            "settlement_completed",
            settlement_id=settlement_id,
            total_amount=total_amount,
            entries_count=len(entries)
        )

        return result

    async def _collect_pending_entries(
        self,
        period_start: datetime,
        period_end: datetime
    ) -> List[LedgerEntry]:
        """收集待结算条目"""
        # 简化实现: 从ledger获取所有PENDING条目
        entries = []
        for entry in self.ledger._entries.values():
            if entry.status == LedgerEntryStatus.PENDING:
                entries.append(entry)
        return entries

    async def _calculate_host_payouts(
        self,
        entries: List[LedgerEntry]
    ) -> Dict[str, float]:
        """计算Host分账"""
        payouts: Dict[str, float] = {}

        for entry in entries:
            host_id = entry.host_id
            if host_id not in payouts:
                payouts[host_id] = 0.0
            payouts[host_id] += entry.amount_nc * self.split_config.host_ratio

        return {k: round(v, 2) for k, v in payouts.items()}

    async def get_settlement(self, settlement_id: str) -> Optional[SettlementResult]:
        """获取结算记录"""
        return self._settlements.get(settlement_id)

    async def list_settlements(
        self,
        period_start: datetime = None,
        period_end: datetime = None
    ) -> List[SettlementResult]:
        """列取结算记录"""
        results = list(self._settlements.values())

        if period_start:
            results = [s for s in results if s.period_start >= period_start]
        if period_end:
            results = [s for s in results if s.period_end <= period_end]

        return results

    async def verify_settlement(self, settlement_id: str) -> bool:
        """验证结算一致性"""
        settlement = self._settlements.get(settlement_id)
        if not settlement:
            return False

        # 验证分账总和
        total_payouts = sum(settlement.host_payouts.values())
        total_split = (
            total_payouts + 
            settlement.platform_revenue_nc + 
            settlement.risk_pool_contribution_nc
        )

        return abs(total_split - settlement.total_amount_nc) < 0.01
