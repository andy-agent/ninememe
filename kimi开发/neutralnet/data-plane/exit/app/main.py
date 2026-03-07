"""
NeutralNet Exit Service

Regional exit point for the NeutralNet data plane.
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

SERVICE_NAME = "exit"
SERVICE_VERSION = "0.1.0"
SERVICE_PORT = 8102


class ExitSession(BaseModel):
    session_id: str
    client_id: str
    region: str
    ip_address: Optional[str] = None
    state: str = "active"
    created_at: datetime = Field(default_factory=datetime.utcnow)


class ExitState:
    def __init__(self):
        self.sessions: dict[str, ExitSession] = {}
        self.region: str = "US"  # Configurable

    async def create_session(self, client_id: str, region: str) -> ExitSession:
        import uuid
        session_id = str(uuid.uuid4())
        session = ExitSession(
            session_id=session_id,
            client_id=client_id,
            region=region
        )
        self.sessions[session_id] = session
        logger.info(f"Created exit session: {session_id} in region {region}")
        return session

    async def close_session(self, session_id: str) -> bool:
        if session_id in self.sessions:
            self.sessions[session_id].state = "closed"
            logger.info(f"Closed exit session: {session_id}")
            return True
        return False


exit_state: Optional[ExitState] = None


@asynccontextmanager
async def lifespan(app: FastAPI) -> AsyncGenerator:
    global exit_state
    logger.info(f"Starting {SERVICE_NAME} service v{SERVICE_VERSION}")
    exit_state = ExitState()
    yield
    logger.info(f"Shutting down {SERVICE_NAME} service")
    exit_state = None


app = FastAPI(
    title="NeutralNet Exit Service",
    description="Regional exit point for NeutralNet",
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
    return {
        "service": SERVICE_NAME,
        "version": SERVICE_VERSION,
        "status": "healthy",
        "region": exit_state.region if exit_state else "unknown"
    }


@app.post("/v1/sessions")
async def create_session(client_id: str, region: str = "US"):
    if exit_state is None:
        raise HTTPException(status_code=503, detail="Exit service not initialized")
    return await exit_state.create_session(client_id, region)


@app.delete("/v1/sessions/{session_id}")
async def close_session(session_id: str):
    if exit_state is None:
        raise HTTPException(status_code=503, detail="Exit service not initialized")
    success = await exit_state.close_session(session_id)
    if not success:
        raise HTTPException(status_code=404, detail="Session not found")
    return {"success": True}


if __name__ == "__main__":
    uvicorn.run("main:app", host="0.0.0.0", port=SERVICE_PORT, reload=True)
