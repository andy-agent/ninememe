"""
NeutralNet Risk Pool
风险池: 资金池管理、理赔流程状态机
"""

from typing import List, Dict, Optional
from dataclasses import dataclass, field
from datetime import datetime
from enum import Enum
import asyncio
import structlog

logger = structlog.get_logger()

class ClaimStatus(Enum):
    """理赔状态"""
    PENDING = "pending"
    UNDER_REVIEW = "under_review"
    APPROVED = "approved"
    REJECTED = "rejected"
    PAID = "paid"

@dataclass
class RiskPoolClaim:
    """理赔申请"""
    id: str
    appeal_case_id: str
    client_id: str
    host_id: str
    amount_nc: float
    reason: str
    status: ClaimStatus
    evidence: Dict = field(default_factory=dict)
    created_at: datetime = field(default_factory=datetime.utcnow)
    resolved_at: Optional[datetime] = None
    payout_tx_id: Optional[str] = None

class RiskPool:
    """风险池"""

    def __init__(self, initial_funding_nc: float = 10000.0):
        self.total_funds_nc = initial_funding_nc
        self.reserved_nc = 0.0
        self.paid_out_nc = 0.0
        self._claims: Dict[str, RiskPoolClaim] = {}
        self._lock = asyncio.Lock()

    async def fund(self, amount_nc: float):
        """向风险池注资"""
        async with self._lock:
            self.total_funds_nc += amount_nc
            logger.info("risk_pool_funded", amount=amount_nc, total=self.total_funds_nc)

    async def contribute_from_settlement(self, amount_nc: float):
        """从结算贡献到风险池"""
        async with self._lock:
            self.total_funds_nc += amount_nc
            logger.info("risk_pool_contribution", amount=amount_nc, total=self.total_funds_nc)

    async def file_claim(
        self,
        appeal_case_id: str,
        client_id: str,
        host_id: str,
        amount_nc: float,
        reason: str,
        evidence: Dict = None
    ) -> RiskPoolClaim:
        """提交理赔申请"""
        import uuid

        claim_id = str(uuid.uuid4())

        claim = RiskPoolClaim(
            id=claim_id,
            appeal_case_id=appeal_case_id,
            client_id=client_id,
            host_id=host_id,
            amount_nc=amount_nc,
            reason=reason,
            status=ClaimStatus.PENDING,
            evidence=evidence or {}
        )

        async with self._lock:
            self._claims[claim_id] = claim
            # 预留资金
            self.reserved_nc += amount_nc

        logger.info(
            "claim_filed",
            claim_id=claim_id,
            appeal_case_id=appeal_case_id,
            amount=amount_nc
        )

        return claim

    async def review_claim(self, claim_id: str, approved: bool, notes: str = None):
        """审核理赔申请"""
        async with self._lock:
            if claim_id not in self._claims:
                raise ValueError(f"Claim {claim_id} not found")

            claim = self._claims[claim_id]

            if approved:
                claim.status = ClaimStatus.APPROVED
            else:
                claim.status = ClaimStatus.REJECTED
                # 释放预留资金
                self.reserved_nc -= claim.amount_nc

            claim.resolved_at = datetime.utcnow()

            logger.info(
                "claim_reviewed",
                claim_id=claim_id,
                approved=approved,
                notes=notes
            )

            return claim

    async def payout_claim(self, claim_id: str, tx_id: str) -> RiskPoolClaim:
        """执行理赔支付"""
        async with self._lock:
            if claim_id not in self._claims:
                raise ValueError(f"Claim {claim_id} not found")

            claim = self._claims[claim_id]

            if claim.status != ClaimStatus.APPROVED:
                raise ValueError(f"Claim {claim_id} is not approved")

            # 执行支付
            self.total_funds_nc -= claim.amount_nc
            self.reserved_nc -= claim.amount_nc
            self.paid_out_nc += claim.amount_nc
            claim.status = ClaimStatus.PAID
            claim.payout_tx_id = tx_id

            logger.info(
                "claim_paid",
                claim_id=claim_id,
                amount=claim.amount_nc,
                tx_id=tx_id
            )

            return claim

    async def get_balance(self) -> Dict:
        """获取风险池余额"""
        async with self._lock:
            return {
                "total_funds_nc": self.total_funds_nc,
                "reserved_nc": self.reserved_nc,
                "available_nc": self.total_funds_nc - self.reserved_nc,
                "paid_out_nc": self.paid_out_nc
            }

    async def list_claims(
        self,
        status: ClaimStatus = None,
        client_id: str = None,
        host_id: str = None
    ) -> List[RiskPoolClaim]:
        """列取理赔申请"""
        async with self._lock:
            results = list(self._claims.values())

            if status:
                results = [c for c in results if c.status == status]
            if client_id:
                results = [c for c in results if c.client_id == client_id]
            if host_id:
                results = [c for c in results if c.host_id == host_id]

            return results
