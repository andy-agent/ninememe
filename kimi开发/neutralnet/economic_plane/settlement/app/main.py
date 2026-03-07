"""
NeutralNet Settlement Service

Daily netting settlement for the NeutralNet economic plane.
"""

import logging
from contextlib import asynccontextmanager
from typing import AsyncGenerator, Optional

from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field
from datetime import datetime, date
from enum import Enum
import uvicorn

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

SERVICE_NAME = "settlement"
SERVICE_VERSION = "0.1.0"
SERVICE_PORT = 8202


class SettlementType(str, Enum):
    NETTING = "netting"
    GROSS = "gross"
    EMERGENCY = "emergency"


class SettlementStatus(str, Enum):
    PENDING = "pending"
    PROCESSING = "processing"
    COMPLETED = "completed"
    FAILED = "failed"


class SettlementResult(BaseModel):
    participant_id: str
    debit_nc: float = 0.0
    credit_nc: float = 0.0
    net_nc: float = 0.0
    transaction_hash: Optional[str] = None
    success: bool = True
    error: Optional[str] = None


class SettlementBatch(BaseModel):
    batch_id: str
    settlement_date: date
    settlement_type: SettlementType
    participant_ids: list[str]
    total_volume_nc: float = 0.0
    platform_fees_nc: float = 0.0
    risk_pool_contribution_nc: float = 0.0
    status: SettlementStatus = SettlementStatus.PENDING
    results: list[SettlementResult] = []
    created_at: datetime = Field(default_factory=datetime.utcnow)
    completed_at: Optional[datetime] = None


class RevenueShareConfig(BaseModel):
    config_id: str
    host_share_percent: float = 70.0
    platform_share_percent: float = 20.0
    risk_pool_percent: float = 5.0
    staking_reward_percent: float = 5.0


class SettlementState:
    def __init__(self):
        self.batches: dict[str, SettlementBatch] = {}
        self.revenue_configs: dict[str, RevenueShareConfig] = {}

    async def create_settlement(
        self,
        settlement_type: SettlementType,
        participant_ids: list[str],
        settlement_date: date
    ) -> SettlementBatch:
        import uuid
        batch_id = str(uuid.uuid4())
        
        batch = SettlementBatch(
            batch_id=batch_id,
            settlement_date=settlement_date,
            settlement_type=settlement_type,
            participant_ids=participant_ids
        )
        
        self.batches[batch_id] = batch
        logger.info(f"Created settlement batch: {batch_id}")
        return batch

    async def execute_settlement(self, batch_id: str) -> SettlementBatch:
        batch = self.batches.get(batch_id)
        if not batch:
            raise HTTPException(status_code=404, detail="Settlement batch not found")
        
        batch.status = SettlementStatus.PROCESSING
        
        # TODO: Implement actual settlement logic
        for participant_id in batch.participant_ids:
            result = SettlementResult(
                participant_id=participant_id,
                net_nc=0.0,
                success=True
            )
            batch.results.append(result)
        
        batch.status = SettlementStatus.COMPLETED
        batch.completed_at = datetime.utcnow()
        
        logger.info(f"Executed settlement batch: {batch_id}")
        return batch

    async def calculate_revenue_share(
        self,
        total_revenue_nc: float,
        config_id: str
    ) -> dict:
        config = self.revenue_configs.get(config_id)
        if not config:
            # Use default config
            config = RevenueShareConfig(config_id="default")
        
        return {
            "host_amount_nc": total_revenue_nc * (config.host_share_percent / 100),
            "platform_amount_nc": total_revenue_nc * (config.platform_share_percent / 100),
            "risk_pool_amount_nc": total_revenue_nc * (config.risk_pool_percent / 100),
            "staking_reward_amount_nc": total_revenue_nc * (config.staking_reward_percent / 100),
        }


settlement_state: Optional[SettlementState] = None


@asynccontextmanager
async def lifespan(app: FastAPI) -> AsyncGenerator:
    global settlement_state
    logger.info(f"Starting {SERVICE_NAME} service v{SERVICE_VERSION}")
    settlement_state = SettlementState()
    yield
    logger.info(f"Shutting down {SERVICE_NAME} service")
    settlement_state = None


app = FastAPI(
    title="NeutralNet Settlement Service",
    description="Daily netting settlement",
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


@app.post("/v1/settlements")
async def create_settlement(
    settlement_type: SettlementType,
    participant_ids: list[str],
    settlement_date: date
):
    if settlement_state is None:
        raise HTTPException(status_code=503, detail="Settlement service not initialized")
    return await settlement_state.create_settlement(
        settlement_type, participant_ids, settlement_date
    )


@app.post("/v1/settlements/{batch_id}/execute")
async def execute_settlement(batch_id: str):
    if settlement_state is None:
        raise HTTPException(status_code=503, detail="Settlement service not initialized")
    return await settlement_state.execute_settlement(batch_id)


@app.get("/v1/settlements/{batch_id}")
async def get_settlement(batch_id: str):
    if settlement_state is None:
        raise HTTPException(status_code=503, detail="Settlement service not initialized")
    batch = settlement_state.batches.get(batch_id)
    if not batch:
        raise HTTPException(status_code=404, detail="Settlement batch not found")
    return batch


@app.post("/v1/revenue-share")
async def calculate_revenue_share(total_revenue_nc: float, config_id: str = "default"):
    if settlement_state is None:
        raise HTTPException(status_code=503, detail="Settlement service not initialized")
    return await settlement_state.calculate_revenue_share(total_revenue_nc, config_id)


if __name__ == "__main__":
    uvicorn.run("main:app", host="0.0.0.0", port=SERVICE_PORT, reload=True)
