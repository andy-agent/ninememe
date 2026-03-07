"""
NeutralNet Ledger Service

Off-chain ledger with WAL, snapshots, and replay for the NeutralNet economic plane.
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

SERVICE_NAME = "ledger"
SERVICE_VERSION = "0.1.0"
SERVICE_PORT = 8201


class LedgerEntryType(str, Enum):
    USAGE = "usage"
    REFUND = "refund"
    PENALTY = "penalty"
    REWARD = "reward"
    DEPOSIT = "deposit"
    WITHDRAWAL = "withdrawal"
    FEE = "fee"
    RISK_CONTRIBUTION = "risk_contribution"
    RISK_PAYOUT = "risk_payout"


class LedgerEntryStatus(str, Enum):
    PENDING = "pending"
    CONFIRMED = "confirmed"
    SETTLED = "settled"
    DISPUTED = "disputed"
    REVERSED = "reversed"
    FAILED = "failed"


class LedgerEntry(BaseModel):
    entry_id: str
    session_id: Optional[str] = None
    client_id: str
    host_id: Optional[str] = None
    entry_type: LedgerEntryType
    status: LedgerEntryStatus = LedgerEntryStatus.PENDING
    amount_nc: float
    fee_nc: float = 0.0
    net_amount_nc: float = 0.0
    description: Optional[str] = None
    created_at: datetime = Field(default_factory=datetime.utcnow)
    settlement_id: Optional[str] = None


class WALEntry(BaseModel):
    sequence_number: int
    operation: str  # insert, update, delete
    table_name: str
    record_id: str
    before_image: Optional[dict] = None
    after_image: Optional[dict] = None
    committed: bool = False
    created_at: datetime = Field(default_factory=datetime.utcnow)


class LedgerSnapshot(BaseModel):
    snapshot_id: str
    from_sequence: int
    to_sequence: int
    snapshot_time: datetime = Field(default_factory=datetime.utcnow)
    account_balances: dict
    total_entries: int
    total_volume_nc: float


class LedgerState:
    def __init__(self):
        self.entries: dict[str, LedgerEntry] = {}
        self.wal: list[WALEntry] = []
        self.snapshots: dict[str, LedgerSnapshot] = {}
        self.account_balances: dict[str, float] = {}
        self.sequence_counter: int = 0

    async def create_entry(self, entry: LedgerEntry) -> LedgerEntry:
        import uuid
        entry.entry_id = str(uuid.uuid4())
        entry.net_amount_nc = entry.amount_nc - entry.fee_nc
        
        # Write to WAL first
        self.sequence_counter += 1
        wal_entry = WALEntry(
            sequence_number=self.sequence_counter,
            operation="insert",
            table_name="ledger_entries",
            record_id=entry.entry_id,
            after_image=entry.dict(),
            committed=True
        )
        self.wal.append(wal_entry)
        
        # Update ledger
        self.entries[entry.entry_id] = entry
        
        # Update account balance
        if entry.client_id not in self.account_balances:
            self.account_balances[entry.client_id] = 0.0
        self.account_balances[entry.client_id] += entry.net_amount_nc
        
        logger.info(f"Created ledger entry: {entry.entry_id}")
        return entry

    async def get_entries(self, client_id: str) -> list[LedgerEntry]:
        return [e for e in self.entries.values() if e.client_id == client_id]

    async def get_balance(self, account_id: str) -> float:
        return self.account_balances.get(account_id, 0.0)

    async def create_snapshot(self) -> LedgerSnapshot:
        import uuid
        snapshot_id = str(uuid.uuid4())
        
        snapshot = LedgerSnapshot(
            snapshot_id=snapshot_id,
            from_sequence=1,
            to_sequence=self.sequence_counter,
            account_balances=self.account_balances.copy(),
            total_entries=len(self.entries),
            total_volume_nc=sum(e.amount_nc for e in self.entries.values())
        )
        
        self.snapshots[snapshot_id] = snapshot
        logger.info(f"Created ledger snapshot: {snapshot_id}")
        return snapshot


ledger_state: Optional[LedgerState] = None


@asynccontextmanager
async def lifespan(app: FastAPI) -> AsyncGenerator:
    global ledger_state
    logger.info(f"Starting {SERVICE_NAME} service v{SERVICE_VERSION}")
    ledger_state = LedgerState()
    yield
    logger.info(f"Shutting down {SERVICE_NAME} service")
    ledger_state = None


app = FastAPI(
    title="NeutralNet Ledger Service",
    description="Off-chain ledger with WAL, snapshots, and replay",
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


@app.post("/v1/entries")
async def create_entry(entry: LedgerEntry):
    if ledger_state is None:
        raise HTTPException(status_code=503, detail="Ledger not initialized")
    return await ledger_state.create_entry(entry)


@app.get("/v1/entries/{client_id}")
async def get_entries(client_id: str):
    if ledger_state is None:
        raise HTTPException(status_code=503, detail="Ledger not initialized")
    return await ledger_state.get_entries(client_id)


@app.get("/v1/balance/{account_id}")
async def get_balance(account_id: str):
    if ledger_state is None:
        raise HTTPException(status_code=503, detail="Ledger not initialized")
    balance = await ledger_state.get_balance(account_id)
    return {"account_id": account_id, "balance_nc": balance}


@app.post("/v1/snapshots")
async def create_snapshot():
    if ledger_state is None:
        raise HTTPException(status_code=503, detail="Ledger not initialized")
    return await ledger_state.create_snapshot()


if __name__ == "__main__":
    uvicorn.run("main:app", host="0.0.0.0", port=SERVICE_PORT, reload=True)
