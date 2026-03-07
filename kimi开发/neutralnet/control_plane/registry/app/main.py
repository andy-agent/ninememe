"""
NeutralNet Registry Service

Node registration and discovery service for the NeutralNet control plane.
"""

import asyncio
import logging
from contextlib import asynccontextmanager
from typing import AsyncGenerator, Optional

from fastapi import FastAPI, HTTPException, Depends, Query, status
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field
from datetime import datetime
import uvicorn

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s'
)
logger = logging.getLogger(__name__)

# Service metadata
SERVICE_NAME = "registry"
SERVICE_VERSION = "0.1.0"
SERVICE_PORT = 8001


# Pydantic models for API

class EndpointCapabilities(BaseModel):
    supported_models: list[str] = Field(default_factory=list)
    max_concurrent_sessions: int = 100
    max_tokens_per_minute: int = 100000
    supports_streaming: bool = True
    supports_batch: bool = False
    features: dict = Field(default_factory=dict)


class Pricing(BaseModel):
    seat_fee_nc: float = 0.0
    per_call_nc: float = 0.0
    per_token_nc: float = 0.0
    per_kb_nc: float = 0.0


class SLAMetrics(BaseModel):
    availability: float = 99.0
    p95_latency_ms: int = 200
    appeal_success_rate: float = 1.0
    recovery_time_s: int = 60
    dispute_rate: float = 0.0


class EndpointInfo(BaseModel):
    id: Optional[str] = None
    name: str
    node_type: str  # "relay", "exit", "sha_api"
    tier: str  # "L0", "L1", "L2"
    region: str
    grpc_address: str
    http_address: Optional[str] = None
    health_check_url: Optional[str] = None
    capabilities: EndpointCapabilities = Field(default_factory=EndpointCapabilities)
    pricing: Pricing = Field(default_factory=Pricing)
    sla: SLAMetrics = Field(default_factory=SLAMetrics)
    version: str = "1.0.0"
    labels: dict = Field(default_factory=dict)


class RegisterEndpointRequest(BaseModel):
    endpoint: EndpointInfo
    signature: str


class RegisterEndpointResponse(BaseModel):
    endpoint_id: str
    registration_token: str
    expires_at: datetime


class HeartbeatRequest(BaseModel):
    endpoint_id: str
    health_status: str  # "healthy", "degraded", "unhealthy", "offline"
    active_sessions: int = 0
    cpu_usage: float = 0.0
    memory_usage: float = 0.0
    metrics: dict = Field(default_factory=dict)
    signature: str


class EndpointFilter(BaseModel):
    node_types: Optional[list[str]] = None
    tiers: Optional[list[str]] = None
    regions: Optional[list[str]] = None
    model_families: Optional[list[str]] = None
    health_statuses: Optional[list[str]] = None
    min_reputation: Optional[float] = None
    require_healthy: bool = True
    labels: Optional[dict] = None


class QueryEndpointsRequest(BaseModel):
    filter: EndpointFilter = Field(default_factory=EndpointFilter)
    page: int = 1
    page_size: int = 50
    sort_by: str = "reputation"  # "reputation", "latency", "price"
    ascending: bool = False


class GenericResponse(BaseModel):
    success: bool
    error_code: Optional[str] = None
    error_message: Optional[str] = None
    timestamp: datetime = Field(default_factory=datetime.utcnow)


# Application state
class RegistryState:
    """In-memory registry state (will be replaced with database)"""
    
    def __init__(self):
        self.endpoints: dict[str, EndpointInfo] = {}
        self.health_status: dict[str, str] = {}
        self.last_heartbeat: dict[str, datetime] = {}
        self.registration_tokens: dict[str, str] = {}
    
    async def register(self, request: RegisterEndpointRequest) -> RegisterEndpointResponse:
        """Register a new endpoint"""
        import uuid
        endpoint_id = str(uuid.uuid4())
        token = str(uuid.uuid4())
        
        endpoint = request.endpoint
        endpoint.id = endpoint_id
        
        self.endpoints[endpoint_id] = endpoint
        self.registration_tokens[endpoint_id] = token
        self.health_status[endpoint_id] = "healthy"
        self.last_heartbeat[endpoint_id] = datetime.utcnow()
        
        logger.info(f"Registered endpoint: {endpoint_id} ({endpoint.name})")
        
        return RegisterEndpointResponse(
            endpoint_id=endpoint_id,
            registration_token=token,
            expires_at=datetime.utcnow()  # TODO: Set actual expiration
        )
    
    async def deregister(self, endpoint_id: str) -> bool:
        """Deregister an endpoint"""
        if endpoint_id in self.endpoints:
            del self.endpoints[endpoint_id]
            del self.health_status[endpoint_id]
            del self.last_heartbeat[endpoint_id]
            if endpoint_id in self.registration_tokens:
                del self.registration_tokens[endpoint_id]
            logger.info(f"Deregistered endpoint: {endpoint_id}")
            return True
        return False
    
    async def heartbeat(self, request: HeartbeatRequest) -> dict:
        """Process heartbeat from endpoint"""
        if request.endpoint_id not in self.endpoints:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail=f"Endpoint not found: {request.endpoint_id}"
            )
        
        self.health_status[request.endpoint_id] = request.health_status
        self.last_heartbeat[request.endpoint_id] = datetime.utcnow()
        
        return {"next_heartbeat_at": datetime.utcnow()}  # TODO: Calculate actual next heartbeat
    
    async def query(self, request: QueryEndpointsRequest) -> list[EndpointInfo]:
        """Query endpoints based on filter"""
        results = []
        
        for endpoint_id, endpoint in self.endpoints.items():
            # Apply filters
            if request.filter.node_types and endpoint.node_type not in request.filter.node_types:
                continue
            if request.filter.tiers and endpoint.tier not in request.filter.tiers:
                continue
            if request.filter.regions and endpoint.region not in request.filter.regions:
                continue
            if request.filter.require_healthy and self.health_status.get(endpoint_id) != "healthy":
                continue
            
            results.append(endpoint)
        
        # Sort results
        if request.sort_by == "latency":
            results.sort(key=lambda e: e.sla.p95_latency_ms, reverse=not request.ascending)
        elif request.sort_by == "price":
            results.sort(key=lambda e: e.pricing.per_call_nc, reverse=not request.ascending)
        else:  # reputation
            results.sort(key=lambda e: e.sla.availability, reverse=not request.ascending)
        
        # Paginate
        start = (request.page - 1) * request.page_size
        end = start + request.page_size
        
        return results[start:end]
    
    async def get(self, endpoint_id: str) -> Optional[EndpointInfo]:
        """Get endpoint by ID"""
        return self.endpoints.get(endpoint_id)


# Global state
registry_state: Optional[RegistryState] = None


@asynccontextmanager
async def lifespan(app: FastAPI) -> AsyncGenerator:
    """Application lifespan manager"""
    global registry_state
    
    # Startup
    logger.info(f"Starting {SERVICE_NAME} service v{SERVICE_VERSION}")
    registry_state = RegistryState()
    logger.info("Registry state initialized")
    
    yield
    
    # Shutdown
    logger.info(f"Shutting down {SERVICE_NAME} service")
    registry_state = None


# Create FastAPI app
app = FastAPI(
    title="NeutralNet Registry Service",
    description="Node registration and discovery service for NeutralNet",
    version=SERVICE_VERSION,
    lifespan=lifespan
)

# Add CORS middleware
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


# API Routes

@app.get("/health")
async def health_check() -> dict:
    """Health check endpoint"""
    return {
        "service": SERVICE_NAME,
        "version": SERVICE_VERSION,
        "status": "healthy",
        "timestamp": datetime.utcnow().isoformat()
    }


@app.post("/v1/endpoints/register", response_model=RegisterEndpointResponse)
async def register_endpoint(request: RegisterEndpointRequest) -> RegisterEndpointResponse:
    """Register a new endpoint"""
    if registry_state is None:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Registry not initialized"
        )
    return await registry_state.register(request)


@app.post("/v1/endpoints/{endpoint_id}/deregister")
async def deregister_endpoint(endpoint_id: str) -> GenericResponse:
    """Deregister an endpoint"""
    if registry_state is None:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Registry not initialized"
        )
    
    success = await registry_state.deregister(endpoint_id)
    if not success:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Endpoint not found: {endpoint_id}"
        )
    
    return GenericResponse(success=True)


@app.post("/v1/endpoints/heartbeat")
async def endpoint_heartbeat(request: HeartbeatRequest) -> dict:
    """Process endpoint heartbeat"""
    if registry_state is None:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Registry not initialized"
        )
    return await registry_state.heartbeat(request)


@app.post("/v1/endpoints/query")
async def query_endpoints(request: QueryEndpointsRequest) -> dict:
    """Query endpoints based on filter"""
    if registry_state is None:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Registry not initialized"
        )
    
    endpoints = await registry_state.query(request)
    return {
        "endpoints": endpoints,
        "total": len(endpoints),
        "page": request.page,
        "page_size": request.page_size
    }


@app.get("/v1/endpoints/{endpoint_id}")
async def get_endpoint(endpoint_id: str) -> EndpointInfo:
    """Get endpoint by ID"""
    if registry_state is None:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Registry not initialized"
        )
    
    endpoint = await registry_state.get(endpoint_id)
    if endpoint is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Endpoint not found: {endpoint_id}"
        )
    
    return endpoint


@app.get("/v1/endpoints")
async def list_endpoints(
    node_type: Optional[str] = Query(None),
    tier: Optional[str] = Query(None),
    region: Optional[str] = Query(None),
    page: int = Query(1, ge=1),
    page_size: int = Query(50, ge=1, le=100)
) -> dict:
    """List all endpoints with optional filtering"""
    if registry_state is None:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Registry not initialized"
        )
    
    filter_req = EndpointFilter(
        node_types=[node_type] if node_type else None,
        tiers=[tier] if tier else None,
        regions=[region] if region else None,
    )
    
    query_req = QueryEndpointsRequest(
        filter=filter_req,
        page=page,
        page_size=page_size
    )
    
    endpoints = await registry_state.query(query_req)
    return {
        "endpoints": endpoints,
        "total": len(endpoints),
        "page": page,
        "page_size": page_size
    }


if __name__ == "__main__":
    uvicorn.run(
        "main:app",
        host="0.0.0.0",
        port=SERVICE_PORT,
        reload=True,
        log_level="info"
    )
