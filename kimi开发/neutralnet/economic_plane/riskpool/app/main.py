"""
NeutralNet Risk Pool Service

Risk pool management and claim processing for the NeutralNet economic plane.
"""

import logging
from contextlib import asynccontextmanager
from typing import AsyncGenerator, Optional

from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field
from datetime import datetime
from enum import Enum
import uvicorn

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

SERVICE_NAME = "riskpool"
SERVICE_VERSION = "0.1.0"
SERVICE_PORT = 8203


class ClaimStatus(str, Enum):
    SUBMITTED = "submitted"
    UNDER_REVIEW = "under_review"
    APPROVED = "approved"
    REJECTED = "rejected"
    PAID = "paid"


class RiskClaim(BaseModel):
    claim_id: str
    appeal_case_id: str
    client_id: str
    host_id: str
    session_id: str
    claim_amount_nc: float
    status: ClaimStatus = ClaimStatus.SUBMITTED
    evidence: list[str] = []
    reviewed_by: Optional[str] = None
    reviewed_at: Optional[datetime] = None
    payout_amount_nc: Optional[float] = None
    payout_entry_id: Optional[str] = None
    created_at: datetime = Field(default_factory=datetime.utcnow)


class RiskPoolState:
    def __init__(self):
        self.claims: dict[str, RiskClaim] = {}
        self.pool_balance_nc: float = 0.0
        self.total_contributions_nc: float = 0.0
        self.total_payouts_nc: float = 0.0

    async def submit_claim(self, claim: RiskClaim) -> RiskClaim:
        import uuid
        claim.claim_id = str(uuid.uuid4())
        self.claims[claim.claim_id] = claim
        logger.info(f"Submitted risk claim: {claim.claim_id}")
        return claim

    async def review_claim(
        self,
        claim_id: str,
        approved: bool,
        payout_amount_nc: Optional[float] = None,
        reviewer_id: str = "system"
    ) -> RiskClaim:
        claim = self.claims.get(claim_id)
        if not claim:
            raise HTTPException(status_code=404, detail="Claim not found")
        
        claim.status = ClaimStatus.APPROVED if approved else ClaimStatus.REJECTED
        claim.reviewed_by = reviewer_id
        claim.reviewed_at = datetime.utcnow()
        
        if approved and payout_amount_nc:
            claim.payout_amount_nc = payout_amount_nc
            self.total_payouts_nc += payout_amount_nc
            self.pool_balance_nc -= payout_amount_nc
        
        logger.info(f"Reviewed claim {claim_id}: {claim.status}")
        return claim

    async def contribute(self, amount_nc: float) -> float:
        self.pool_balance_nc += amount_nc
        self.total_contributions_nc += amount_nc
        logger.info(f"Contributed {amount_nc} NC to risk pool")
        return self.pool_balance_nc

    async def get_stats(self) -> dict:
        return {
            "pool_balance_nc": self.pool_balance_nc,
            "total_contributions_nc": self.total_contributions_nc,
            "total_payouts_nc": self.total_payouts_nc,
            "total_claims": len(self.claims),
            "pending_claims": len([c for c in self.claims.values() if c.status == ClaimStatus.SUBMITTED]),
        }


riskpool_state: Optional[RiskPoolState] = None


@asynccontextmanager
async def lifespan(app: FastAPI) -> AsyncGenerator:
    global riskpool_state
    logger.info(f"Starting {SERVICE_NAME} service v{SERVICE_VERSION}")
    riskpool_state = RiskPoolState()
    yield
    logger.info(f"Shutting down {SERVICE_NAME} service")
    riskpool_state = None


app = FastAPI(
    title="NeutralNet Risk Pool Service",
    description="Risk pool management and claim processing",
    version=SERVICE_VERSION,
    lifespan=lifespan
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.get("/health")
async def health_check():
    return {"service": SERVICE_NAME, "version": SERVICE_VERSION, "status": "healthy"}


@app.post("/v1/claims")
async def submit_claim(claim: RiskClaim):
    if riskpool_state is None:
        raise HTTPException(status_code=503, detail="Risk pool not initialized")
    return await riskpool_state.submit_claim(claim)


@app.patch("/v1/claims/{claim_id}")
async def review_claim(
    claim_id: str,
    approved: bool,
    payout_amount_nc: Optional[float] = None,
    reviewer_id: str = "system"
):
    if riskpool_state is None:
        raise HTTPException(status_code=503, detail="Risk pool not initialized")
    return await riskpool_state.review_claim(claim_id, approved, payout_amount_nc, reviewer_id)


@app.get("/v1/claims/{claim_id}")
async def get_claim(claim_id: str):
    if riskpool_state is None:
        raise HTTPException(status_code=503, detail="Risk pool not initialized")
    claim = riskpool_state.claims.get(claim_id)
    if not claim:
        raise HTTPException(status_code=404, detail="Claim not found")
    return claim


@app.post("/v1/contribute")
async def contribute(amount_nc: float):
    if riskpool_state is None:
        raise HTTPException(status_code=503, detail="Risk pool not initialized")
    new_balance = await riskpool_state.contribute(amount_nc)
    return {"pool_balance_nc": new_balance}


@app.get("/v1/stats")
async def get_stats():
    if riskpool_state is None:
        raise HTTPException(status_code=503, detail="Risk pool not initialized")
    return await riskpool_state.get_stats()


if __name__ == "__main__":
    uvicorn.run("main:app", host="0.0.0.0", port=SERVICE_PORT, reload=True)
