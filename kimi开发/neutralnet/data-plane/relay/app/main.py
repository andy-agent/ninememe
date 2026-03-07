"""
NeutralNet Relay Service

Connection relay and forwarding for the NeutralNet data plane.
"""

import logging
from contextlib import asynccontextmanager
from typing import AsyncGenerator, Optional

from fastapi import FastAPI, HTTPException, WebSocket
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field
from datetime import datetime
import uvicorn

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

SERVICE_NAME = "relay"
SERVICE_VERSION = "0.1.0"
SERVICE_PORT = 8101


class RelaySession(BaseModel):
    session_id: str
    client_id: str
    endpoint_id: Optional[str] = None
    state: str = "active"  # active, paused, closed
    created_at: datetime = Field(default_factory=datetime.utcnow)
    bytes_in: int = 0
    bytes_out: int = 0


class RelayState:
    def __init__(self):
        self.sessions: dict[str, RelaySession] = {}
        self.active_connections: int = 0

    async def create_session(self, client_id: str) -> RelaySession:
        import uuid
        session_id = str(uuid.uuid4())
        session = RelaySession(session_id=session_id, client_id=client_id)
        self.sessions[session_id] = session
        self.active_connections += 1
        logger.info(f"Created relay session: {session_id}")
        return session

    async def close_session(self, session_id: str) -> bool:
        if session_id in self.sessions:
            self.sessions[session_id].state = "closed"
            self.active_connections -= 1
            logger.info(f"Closed relay session: {session_id}")
            return True
        return False

    async def get_stats(self) -> dict:
        return {
            "active_sessions": self.active_connections,
            "total_sessions": len(self.sessions),
            "bytes_in": sum(s.bytes_in for s in self.sessions.values()),
            "bytes_out": sum(s.bytes_out for s in self.sessions.values()),
        }


relay_state: Optional[RelayState] = None


@asynccontextmanager
async def lifespan(app: FastAPI) -> AsyncGenerator:
    global relay_state
    logger.info(f"Starting {SERVICE_NAME} service v{SERVICE_VERSION}")
    relay_state = RelayState()
    yield
    logger.info(f"Shutting down {SERVICE_NAME} service")
    relay_state = None


app = FastAPI(
    title="NeutralNet Relay Service",
    description="Connection relay and forwarding",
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


@app.post("/v1/sessions")
async def create_session(client_id: str):
    if relay_state is None:
        raise HTTPException(status_code=503, detail="Relay not initialized")
    return await relay_state.create_session(client_id)


@app.delete("/v1/sessions/{session_id}")
async def close_session(session_id: str):
    if relay_state is None:
        raise HTTPException(status_code=503, detail="Relay not initialized")
    success = await relay_state.close_session(session_id)
    if not success:
        raise HTTPException(status_code=404, detail="Session not found")
    return {"success": True}


@app.get("/v1/stats")
async def get_stats():
    if relay_state is None:
        raise HTTPException(status_code=503, detail="Relay not initialized")
    return await relay_state.get_stats()


@app.websocket("/v1/ws/{session_id}")
async def websocket_endpoint(websocket: WebSocket, session_id: str):
    await websocket.accept()
    try:
        while True:
            data = await websocket.receive_text()
            # TODO: Implement relay logic
            await websocket.send_text(f"Relayed: {data}")
    except Exception as e:
        logger.error(f"WebSocket error: {e}")
    finally:
        await websocket.close()


if __name__ == "__main__":
    uvicorn.run("main:app", host="0.0.0.0", port=SERVICE_PORT, reload=True)
