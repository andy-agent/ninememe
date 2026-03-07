"""
NeutralNet SHA Service

Secure Hosted Agent - account pool and adapter layer for the NeutralNet data plane.
"""

import logging
from contextlib import asynccontextmanager
from typing import AsyncGenerator, Optional

from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field
from datetime import datetime
import uvicorn

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

SERVICE_NAME = "sha"
SERVICE_VERSION = "0.1.0"
SERVICE_PORT = 8103


class SHAAccount(BaseModel):
    account_id: str
    account_name: str
    provider: str  # "openai", "anthropic", "google", etc.
    status: str = "standby"  # active, standby, cooldown, suspended
    health_status: str = "healthy"
    current_sessions: int = 0
    max_sessions: int = 10
    consecutive_failures: int = 0


class InvokeRequest(BaseModel):
    session_id: str
    request_id: str
    model: str
    provider: str
    messages: list[dict]
    temperature: float = 0.7
    max_tokens: int = 1024
    stream: bool = False
    timeout_ms: int = 30000


class InvokeResponse(BaseModel):
    request_id: str
    session_id: str
    content: str
    usage: dict
    finish_reason: str
    provider: str
    model: str
    latency_ms: int
    account_id: str


class SHAState:
    def __init__(self):
        self.accounts: dict[str, SHAAccount] = {}
        self.active_account: Optional[str] = None
        self.provider_adapters: dict[str, dict] = {}

    async def add_account(self, account: SHAAccount) -> SHAAccount:
        self.accounts[account.account_id] = account
        if self.active_account is None:
            self.active_account = account.account_id
            account.status = "active"
        logger.info(f"Added SHA account: {account.account_id}")
        return account

    async def get_active_account(self) -> Optional[SHAAccount]:
        if self.active_account and self.active_account in self.accounts:
            return self.accounts[self.active_account]
        return None

    async def failover(self, failed_account_id: str) -> Optional[SHAAccount]:
        """Failover to standby account"""
        if failed_account_id in self.accounts:
            self.accounts[failed_account_id].status = "cooldown"
        
        # Find standby account
        for account_id, account in self.accounts.items():
            if account.status == "standby" and account.health_status == "healthy":
                self.active_account = account_id
                account.status = "active"
                logger.info(f"Failover to account: {account_id}")
                return account
        
        logger.error("No standby account available for failover")
        return None

    async def invoke(self, request: InvokeRequest) -> InvokeResponse:
        account = await self.get_active_account()
        if not account:
            raise HTTPException(status_code=503, detail="No active SHA account")
        
        # TODO: Implement actual provider invocation
        import time
        start = time.time()
        
        # Simulate invocation
        latency_ms = int((time.time() - start) * 1000)
        
        return InvokeResponse(
            request_id=request.request_id,
            session_id=request.session_id,
            content="Simulated response from SHA",
            usage={"input_tokens": 10, "output_tokens": 20, "total_tokens": 30},
            finish_reason="stop",
            provider=request.provider,
            model=request.model,
            latency_ms=latency_ms,
            account_id=account.account_id
        )


sha_state: Optional[SHAState] = None


@asynccontextmanager
async def lifespan(app: FastAPI) -> AsyncGenerator:
    global sha_state
    logger.info(f"Starting {SERVICE_NAME} service v{SERVICE_VERSION}")
    sha_state = SHAState()
    yield
    logger.info(f"Shutting down {SERVICE_NAME} service")
    sha_state = None


app = FastAPI(
    title="NeutralNet SHA Service",
    description="Secure Hosted Agent - account pool and adapter layer",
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
    active = await sha_state.get_active_account() if sha_state else None
    return {
        "service": SERVICE_NAME,
        "version": SERVICE_VERSION,
        "status": "healthy",
        "active_account": active.account_id if active else None
    }


@app.post("/v1/accounts")
async def add_account(account: SHAAccount):
    if sha_state is None:
        raise HTTPException(status_code=503, detail="SHA service not initialized")
    return await sha_state.add_account(account)


@app.get("/v1/accounts")
async def list_accounts():
    if sha_state is None:
        raise HTTPException(status_code=503, detail="SHA service not initialized")
    return list(sha_state.accounts.values())


@app.post("/v1/invoke")
async def invoke(request: InvokeRequest):
    if sha_state is None:
        raise HTTPException(status_code=503, detail="SHA service not initialized")
    return await sha_state.invoke(request)


@app.post("/v1/failover/{failed_account_id}")
async def failover(failed_account_id: str):
    if sha_state is None:
        raise HTTPException(status_code=503, detail="SHA service not initialized")
    new_account = await sha_state.failover(failed_account_id)
    if not new_account:
        raise HTTPException(status_code=503, detail="Failover failed - no standby account")
    return {"failover_success": True, "new_account": new_account}


if __name__ == "__main__":
    uvicorn.run("main:app", host="0.0.0.0", port=SERVICE_PORT, reload=True)
