"""
NeutralNet Appeal System
申诉工单系统: 创建/更新/关闭, SLA计时, 违约惩罚
"""

from typing import List, Optional, Dict, Any
from dataclasses import dataclass, field
from datetime import datetime, timedelta
from enum import Enum
import asyncio
import structlog
from control_plane.models import AppealCase, AppealStatus

logger = structlog.get_logger()

class AppealReason(Enum):
    """申诉原因"""
    SERVICE_UNAVAILABLE = "service_unavailable"
    HIGH_LATENCY = "high_latency"
    INCORRECT_RESPONSE = "incorrect_response"
    BILLING_DISPUTE = "billing_dispute"
    WRONGFUL_BAN = "wrongful_ban"

@dataclass
class AppealKPI:
    """申诉KPI指标"""
    success_rate: float  # 申诉成功率
    avg_resolution_time_hours: float  # 平均解决时长
    dispute_rate: float  # 争议率

class AppealSystem:
    """申诉系统"""

    SLA_HOURS = 48  # SLA: 48小时内必须响应

    def __init__(self):
        self._cases: Dict[str, AppealCase] = {}
        self._lock = asyncio.Lock()

    async def create_case(
        self,
        session_id: str,
        client_id: str,
        host_id: str,
        reason: AppealReason,
        description: str,
        evidence: Dict[str, Any] = None
    ) -> AppealCase:
        """创建申诉工单"""
        import uuid

        case_id = str(uuid.uuid4())
        case = AppealCase(
            id=case_id,
            session_id=session_id,
            client_id=client_id,
            host_id=host_id,
            reason=description,
            evidence=evidence or {},
            status=AppealStatus.OPEN,
            opened_at=datetime.utcnow(),
            sla_deadline=datetime.utcnow() + timedelta(hours=self.SLA_HOURS)
        )

        async with self._lock:
            self._cases[case_id] = case

        logger.info(
            "appeal_case_created",
            case_id=case_id,
            session_id=session_id,
            reason=reason.value
        )

        return case

    async def update_case(
        self,
        case_id: str,
        status: AppealStatus,
        resolution: str = None,
        penalty_nc: float = 0.0
    ) -> AppealCase:
        """更新申诉工单"""
        async with self._lock:
            if case_id not in self._cases:
                raise ValueError(f"Case {case_id} not found")

            case = self._cases[case_id]
            case.status = status
            case.resolved_at = datetime.utcnow()

            if resolution:
                case.resolution = resolution
            if penalty_nc > 0:
                case.penalty_applied_nc = penalty_nc

            logger.info(
                "appeal_case_updated",
                case_id=case_id,
                status=status.value,
                penalty=penalty_nc
            )

            return case

    async def resolve_case(
        self,
        case_id: str,
        approved: bool,
        resolution: str,
        apply_penalty: bool = False
    ) -> AppealCase:
        """解决申诉工单"""
        penalty = 0.0
        if apply_penalty and not approved:
            # 计算惩罚金额
            penalty = await self._calculate_penalty(case_id)

        status = AppealStatus.RESOLVED if approved else AppealStatus.REJECTED
        return await self.update_case(case_id, status, resolution, penalty)

    async def _calculate_penalty(self, case_id: str) -> float:
        """计算惩罚金额"""
        # 简化实现: 固定惩罚金额
        return 50.0

    async def check_sla_violations(self) -> List[AppealCase]:
        """检查SLA违规"""
        now = datetime.utcnow()
        violations = []

        async with self._lock:
            for case in self._cases.values():
                if case.status in [AppealStatus.OPEN, AppealStatus.UNDER_REVIEW]:
                    if case.sla_deadline < now:
                        violations.append(case)

        return violations

    async def get_kpi(self, host_id: str = None) -> AppealKPI:
        """获取申诉KPI"""
        async with self._lock:
            cases = list(self._cases.values())
            if host_id:
                cases = [c for c in cases if c.host_id == host_id]

            if not cases:
                return AppealKPI(0.0, 0.0, 0.0)

            # 计算成功率
            resolved = [c for c in cases if c.status == AppealStatus.RESOLVED]
            success_rate = len(resolved) / len(cases) if cases else 0.0

            # 平均解决时长
            resolution_times = []
            for c in cases:
                if c.resolved_at and c.opened_at:
                    hours = (c.resolved_at - c.opened_at).total_seconds() / 3600
                    resolution_times.append(hours)
            avg_time = sum(resolution_times) / len(resolution_times) if resolution_times else 0.0

            # 争议率
            disputed = [c for c in cases if c.status == AppealStatus.UNDER_REVIEW]
            dispute_rate = len(disputed) / len(cases) if cases else 0.0

            return AppealKPI(success_rate, avg_time, dispute_rate)

    async def list_cases(
        self,
        status: AppealStatus = None,
        host_id: str = None,
        client_id: str = None
    ) -> List[AppealCase]:
        """列取申诉工单"""
        async with self._lock:
            results = list(self._cases.values())

            if status:
                results = [c for c in results if c.status == status]
            if host_id:
                results = [c for c in results if c.host_id == host_id]
            if client_id:
                results = [c for c in results if c.client_id == client_id]

            return results
