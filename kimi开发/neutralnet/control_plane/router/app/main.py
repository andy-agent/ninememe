"""
NeutralNet Router Service

Explicit tier-based routing with fallback for the NeutralNet control plane.
"""

import asyncio
import logging
from contextlib import asynccontextmanager
from typing import AsyncGenerator, Optional

from fastapi import FastAPI, HTTPException, status
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field
from datetime import datetime
import uvicorn

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

SERVICE_NAME = "router"
SERVICE_VERSION = "0.1.0"
SERVICE_PORT = 8002


class RoutingWeights(BaseModel):
    reputation_weight: float = 0.3
    latency_weight: float = 0.3
    price_weight: float = 0.2
    availability_weight: float = 0.2


class RouteSelection(BaseModel):
    route_id: str
    session_id: Optional[str] = None
    primary_relay: Optional[dict] = None
    primary_exit: Optional[dict] = None
    primary_sha: Optional[dict] = None
    fallback_relay: Optional[dict] = None
    fallback_exit: Optional[dict] = None
    fallback_sha: Optional[dict] = None
    tier: str
    estimated_cost_nc: float = 0.0
    estimated_latency_ms: int = 0
    route_score: float = 0.0
    selection_reason: str = ""


class DiscoverRouteRequest(BaseModel):
    needs_residential: bool = False
    needs_sha: bool = False
    target_region: str
    model_family: str
    latency_budget_ms: int = 1000
    budget_nc: float
    client_id: str
    session_id: Optional[str] = None
    policy_id: Optional[str] = None
    custom_weights: Optional[RoutingWeights] = None


class DiscoverRouteResponse(BaseModel):
    route: RouteSelection


class TriggerFallbackRequest(BaseModel):
    route_id: str
    session_id: str
    failed_endpoint_id: str
    failure_reason: str


class RouterState:
    def __init__(self):
        self.routes: dict[str, RouteSelection] = {}
        self.policies: dict[str, dict] = {}

    async def discover_route(self, request: DiscoverRouteRequest) -> RouteSelection:
        import uuid
        route_id = str(uuid.uuid4())
        
        # TODO: Implement actual routing logic
        route = RouteSelection(
            route_id=route_id,
            session_id=request.session_id,
            tier="L2" if request.needs_sha else ("L1" if request.needs_residential else "L0"),
            estimated_cost_nc=request.budget_nc * 0.1,
            estimated_latency_ms=request.latency_budget_ms // 2,
            route_score=0.95,
            selection_reason="Default routing (placeholder)"
        )
        
        self.routes[route_id] = route
        logger.info(f"Discovered route: {route_id} for session {request.session_id}")
        return route

    async def trigger_fallback(self, request: TriggerFallbackRequest) -> RouteSelection:
        route = self.routes.get(request.route_id)
        if not route:
            raise HTTPException(status_code=404, detail="Route not found")
        
        # TODO: Implement actual fallback logic
        logger.info(f"Triggered fallback for route: {request.route_id}")
        return route


router_state: Optional[RouterState] = None


@asynccontextmanager
async def lifespan(app: FastAPI) -> AsyncGenerator:
    global router_state
    logger.info(f"Starting {SERVICE_NAME} service v{SERVICE_VERSION}")
    router_state = RouterState()
    yield
    logger.info(f"Shutting down {SERVICE_NAME} service")
    router_state = None


app = FastAPI(
    title="NeutralNet Router Service",
    description="Explicit tier-based routing with fallback",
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


@app.post("/v1/routes/discover", response_model=DiscoverRouteResponse)
async def discover_route(request: DiscoverRouteRequest) -> DiscoverRouteResponse:
    if router_state is None:
        raise HTTPException(status_code=503, detail="Router not initialized")
    route = await router_state.discover_route(request)
    return DiscoverRouteResponse(route=route)


@app.post("/v1/routes/fallback")
async def trigger_fallback(request: TriggerFallbackRequest):
    if router_state is None:
        raise HTTPException(status_code=503, detail="Router not initialized")
    route = await router_state.trigger_fallback(request)
    return {"fallback_activated": True, "new_route": route}


if __name__ == "__main__":
    uvicorn.run("main:app", host="0.0.0.0", port=SERVICE_PORT, reload=True)
