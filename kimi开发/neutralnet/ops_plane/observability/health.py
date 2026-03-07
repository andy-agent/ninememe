"""
NeutralNet Health Check Module

Implements Kubernetes-style health probes:
- /health/live (Liveness Probe)
- /health/ready (Readiness Probe)  
- /health/startup (Startup Probe)

Technical Stack: FastAPI + Health Check Pattern
"""

import os
import time
import asyncio
import logging
from typing import Dict, List, Optional, Callable, Any, Coroutine
from dataclasses import dataclass, field
from enum import Enum
from datetime import datetime, timedelta

from fastapi import APIRouter, HTTPException, status
from pydantic import BaseModel

logger = logging.getLogger(__name__)


class HealthStatus(str, Enum):
    """Health check status values."""
    HEALTHY = "healthy"
    UNHEALTHY = "unhealthy"
    DEGRADED = "degraded"
    UNKNOWN = "unknown"


class ProbeType(str, Enum):
    """Types of health probes."""
    LIVENESS = "liveness"
    READINESS = "readiness"
    STARTUP = "startup"


@dataclass
class HealthCheckResult:
    """Result of a health check."""
    name: str
    status: HealthStatus
    message: Optional[str] = None
    details: Dict[str, Any] = field(default_factory=dict)
    response_time_ms: float = 0.0
    last_checked: Optional[datetime] = None
    
    def to_dict(self) -> Dict[str, Any]:
        """Convert to dictionary."""
        return {
            "name": self.name,
            "status": self.status.value,
            "message": self.message,
            "details": self.details,
            "response_time_ms": round(self.response_time_ms, 3),
            "last_checked": self.last_checked.isoformat() if self.last_checked else None,
        }


@dataclass
class HealthConfig:
    """Configuration for health checks."""
    
    # Liveness check settings
    liveness_enabled: bool = True
    liveness_path: str = "/health/live"
    liveness_failure_threshold: int = 3
    
    # Readiness check settings
    readiness_enabled: bool = True
    readiness_path: str = "/health/ready"
    readiness_failure_threshold: int = 3
    
    # Startup check settings
    startup_enabled: bool = True
    startup_path: str = "/health/startup"
    startup_failure_threshold: int = 3
    
    # General settings
    check_timeout_seconds: float = 5.0
    cache_ttl_seconds: float = 5.0
    detailed_response: bool = True


class HealthCheck(BaseModel):
    """Model for health check registration."""
    name: str
    check_func: Callable[[], Coroutine[Any, Any, HealthCheckResult]]
    probe_types: List[ProbeType]
    critical: bool = False  # If True, failure makes entire probe fail
    timeout_seconds: float = 5.0


class HealthRegistry:
    """
    Registry for health checks.
    
    Manages registration and execution of health checks for different probe types.
    """
    
    _instance: Optional['HealthRegistry'] = None
    
    def __new__(cls):
        if cls._instance is None:
            cls._instance = super().__new__(cls)
            cls._instance._initialized = False
        return cls._instance
    
    def __init__(self):
        if self._initialized:
            return
        
        self.config = HealthConfig()
        self._checks: Dict[str, HealthCheck] = {}
        self._probe_checks: Dict[ProbeType, List[str]] = {
            ProbeType.LIVENESS: [],
            ProbeType.READINESS: [],
            ProbeType.STARTUP: [],
        }
        self._cache: Dict[str, tuple[HealthCheckResult, datetime]] = {}
        self._startup_complete: bool = False
        self._startup_time: Optional[datetime] = None
        self._initialized = True
        
        logger.info("Health registry initialized")
    
    def register(
        self,
        name: str,
        check_func: Callable[[], Coroutine[Any, Any, HealthCheckResult]],
        probe_types: List[ProbeType] = None,
        critical: bool = False,
        timeout_seconds: float = 5.0
    ) -> None:
        """
        Register a health check.
        
        Args:
            name: Unique name for the check
            check_func: Async function that returns HealthCheckResult
            probe_types: Which probe types to include this check in
            critical: If True, failure makes entire probe fail
            timeout_seconds: Timeout for the check
        """
        probe_types = probe_types or [ProbeType.READINESS]
        
        if name in self._checks:
            logger.warning(f"Health check '{name}' already registered, updating")
        
        self._checks[name] = HealthCheck(
            name=name,
            check_func=check_func,
            probe_types=probe_types,
            critical=critical,
            timeout_seconds=timeout_seconds
        )
        
        for probe_type in probe_types:
            if name not in self._probe_checks[probe_type]:
                self._probe_checks[probe_type].append(name)
        
        logger.info(f"Registered health check '{name}' for probes: {[p.value for p in probe_types]}")
    
    def unregister(self, name: str) -> None:
        """Unregister a health check."""
        if name in self._checks:
            check = self._checks.pop(name)
            for probe_type in check.probe_types:
                if name in self._probe_checks[probe_type]:
                    self._probe_checks[probe_type].remove(name)
            logger.info(f"Unregistered health check '{name}'")
    
    async def run_check(self, name: str) -> HealthCheckResult:
        """Run a single health check."""
        check = self._checks.get(name)
        if not check:
            return HealthCheckResult(
                name=name,
                status=HealthStatus.UNKNOWN,
                message=f"Health check '{name}' not found"
            )
        
        # Check cache
        if name in self._cache:
            cached_result, cached_time = self._cache[name]
            if datetime.utcnow() - cached_time < timedelta(seconds=self.config.cache_ttl_seconds):
                return cached_result
        
        start_time = time.time()
        try:
            result = await asyncio.wait_for(
                check.check_func(),
                timeout=check.timeout_seconds
            )
            result.response_time_ms = (time.time() - start_time) * 1000
            result.last_checked = datetime.utcnow()
        except asyncio.TimeoutError:
            result = HealthCheckResult(
                name=name,
                status=HealthStatus.UNHEALTHY,
                message=f"Health check '{name}' timed out after {check.timeout_seconds}s",
                response_time_ms=(time.time() - start_time) * 1000,
                last_checked=datetime.utcnow()
            )
        except Exception as e:
            result = HealthCheckResult(
                name=name,
                status=HealthStatus.UNHEALTHY,
                message=f"Health check '{name}' failed: {str(e)}",
                response_time_ms=(time.time() - start_time) * 1000,
                last_checked=datetime.utcnow()
            )
        
        # Cache result
        self._cache[name] = (result, datetime.utcnow())
        return result
    
    async def run_probe(self, probe_type: ProbeType) -> Dict[str, Any]:
        """Run all checks for a probe type."""
        check_names = self._probe_checks.get(probe_type, [])
        
        if not check_names:
            return {
                "status": HealthStatus.HEALTHY.value,
                "checks": [],
                "timestamp": datetime.utcnow().isoformat()
            }
        
        results = await asyncio.gather(*[
            self.run_check(name) for name in check_names
        ])
        
        # Determine overall status
        overall_status = HealthStatus.HEALTHY
        for result in results:
            if result.status == HealthStatus.UNHEALTHY:
                check = self._checks.get(result.name)
                if check and check.critical:
                    overall_status = HealthStatus.UNHEALTHY
                    break
                elif overall_status == HealthStatus.HEALTHY:
                    overall_status = HealthStatus.DEGRADED
            elif result.status == HealthStatus.DEGRADED and overall_status == HealthStatus.HEALTHY:
                overall_status = HealthStatus.DEGRADED
        
        response = {
            "status": overall_status.value,
            "timestamp": datetime.utcnow().isoformat(),
            "checks": [r.to_dict() for r in results] if self.config.detailed_response else [],
        }
        
        # Add summary
        healthy_count = sum(1 for r in results if r.status == HealthStatus.HEALTHY)
        response["summary"] = {
            "total": len(results),
            "healthy": healthy_count,
            "unhealthy": sum(1 for r in results if r.status == HealthStatus.UNHEALTHY),
            "degraded": sum(1 for r in results if r.status == HealthStatus.DEGRADED),
        }
        
        return response
    
    def mark_startup_complete(self) -> None:
        """Mark startup as complete."""
        self._startup_complete = True
        self._startup_time = datetime.utcnow()
        logger.info("Startup marked as complete")
    
    def is_startup_complete(self) -> bool:
        """Check if startup is complete."""
        return self._startup_complete


# Global registry instance
_health_registry: Optional[HealthRegistry] = None


def get_health_registry() -> HealthRegistry:
    """Get the global health registry instance."""
    global _health_registry
    if _health_registry is None:
        _health_registry = HealthRegistry()
    return _health_registry


# ============================================================================
# Built-in Health Checks
# ============================================================================

async def check_basic_liveness() -> HealthCheckResult:
    """Basic liveness check - service is running."""
    return HealthCheckResult(
        name="basic_liveness",
        status=HealthStatus.HEALTHY,
        message="Service is alive"
    )


async def check_startup_status() -> HealthCheckResult:
    """Check if startup is complete."""
    registry = get_health_registry()
    if registry.is_startup_complete():
        return HealthCheckResult(
            name="startup_status",
            status=HealthStatus.HEALTHY,
            message="Startup complete"
        )
    return HealthCheckResult(
        name="startup_status",
        status=HealthStatus.UNHEALTHY,
        message="Startup not yet complete"
    )


async def create_database_check(db_pool) -> Callable[[], Coroutine[Any, Any, HealthCheckResult]]:
    """Create a database health check."""
    async def check() -> HealthCheckResult:
        start_time = time.time()
        try:
            # Simple query to verify database connectivity
            result = await db_pool.fetchval("SELECT 1")
            if result == 1:
                return HealthCheckResult(
                    name="database",
                    status=HealthStatus.HEALTHY,
                    message="Database connection is healthy",
                    response_time_ms=(time.time() - start_time) * 1000
                )
            return HealthCheckResult(
                name="database",
                status=HealthStatus.UNHEALTHY,
                message="Database health check returned unexpected result"
            )
        except Exception as e:
            return HealthCheckResult(
                name="database",
                status=HealthStatus.UNHEALTHY,
                message=f"Database health check failed: {str(e)}"
            )
    return check


async def create_redis_check(redis_client) -> Callable[[], Coroutine[Any, Any, HealthCheckResult]]:
    """Create a Redis health check."""
    async def check() -> HealthCheckResult:
        start_time = time.time()
        try:
            pong = await redis_client.ping()
            if pong:
                return HealthCheckResult(
                    name="redis",
                    status=HealthStatus.HEALTHY,
                    message="Redis connection is healthy",
                    response_time_ms=(time.time() - start_time) * 1000
                )
            return HealthCheckResult(
                name="redis",
                status=HealthStatus.UNHEALTHY,
                message="Redis ping failed"
            )
        except Exception as e:
            return HealthCheckResult(
                name="redis",
                status=HealthStatus.UNHEALTHY,
                message=f"Redis health check failed: {str(e)}"
            )
    return check


async def create_memory_check(
    max_memory_percent: float = 90.0
) -> Callable[[], Coroutine[Any, Any, HealthCheckResult]]:
    """Create a memory usage health check."""
    import psutil
    
    async def check() -> HealthCheckResult:
        memory = psutil.virtual_memory()
        status = HealthStatus.HEALTHY
        if memory.percent > max_memory_percent:
            status = HealthStatus.UNHEALTHY
        elif memory.percent > max_memory_percent * 0.8:
            status = HealthStatus.DEGRADED
        
        return HealthCheckResult(
            name="memory",
            status=status,
            message=f"Memory usage: {memory.percent}%",
            details={
                "percent": memory.percent,
                "available_mb": memory.available // (1024 * 1024),
                "used_mb": memory.used // (1024 * 1024),
                "total_mb": memory.total // (1024 * 1024),
            }
        )
    return check


async def create_disk_check(
    path: str = "/",
    max_usage_percent: float = 90.0
) -> Callable[[], Coroutine[Any, Any, HealthCheckResult]]:
    """Create a disk usage health check."""
    import psutil
    
    async def check() -> HealthCheckResult:
        disk = psutil.disk_usage(path)
        status = HealthStatus.HEALTHY
        if disk.percent > max_usage_percent:
            status = HealthStatus.UNHEALTHY
        elif disk.percent > max_usage_percent * 0.8:
            status = HealthStatus.DEGRADED
        
        return HealthCheckResult(
            name="disk",
            status=status,
            message=f"Disk usage: {disk.percent}%",
            details={
                "path": path,
                "percent": disk.percent,
                "free_gb": disk.free // (1024 * 1024 * 1024),
                "used_gb": disk.used // (1024 * 1024 * 1024),
                "total_gb": disk.total // (1024 * 1024 * 1024),
            }
        )
    return check


# ============================================================================
# FastAPI Router
# ============================================================================

def create_health_router() -> APIRouter:
    """Create FastAPI router with health endpoints."""
    router = APIRouter(tags=["health"])
    registry = get_health_registry()
    
    @router.get(registry.config.liveness_path)
    async def liveness_probe():
        """
        Liveness probe - indicates if the service is running.
        
        Kubernetes uses this to determine if the container should be restarted.
        """
        if not registry.config.liveness_enabled:
            return {"status": HealthStatus.HEALTHY.value}
        
        result = await registry.run_probe(ProbeType.LIVENESS)
        
        if result["status"] == HealthStatus.UNHEALTHY.value:
            raise HTTPException(
                status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
                detail=result
            )
        
        return result
    
    @router.get(registry.config.readiness_path)
    async def readiness_probe():
        """
        Readiness probe - indicates if the service is ready to receive traffic.
        
        Kubernetes uses this to determine if the pod should receive traffic.
        """
        if not registry.config.readiness_enabled:
            return {"status": HealthStatus.HEALTHY.value}
        
        result = await registry.run_probe(ProbeType.READINESS)
        
        if result["status"] == HealthStatus.UNHEALTHY.value:
            raise HTTPException(
                status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
                detail=result
            )
        
        return result
    
    @router.get(registry.config.startup_path)
    async def startup_probe():
        """
        Startup probe - indicates if the service has completed startup.
        
        Kubernetes uses this during container startup before enabling liveness/readiness.
        """
        if not registry.config.startup_enabled:
            return {"status": HealthStatus.HEALTHY.value}
        
        result = await registry.run_probe(ProbeType.STARTUP)
        
        if result["status"] == HealthStatus.UNHEALTHY.value:
            raise HTTPException(
                status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
                detail=result
            )
        
        # Mark startup complete if all checks pass
        if result["status"] == HealthStatus.HEALTHY.value:
            registry.mark_startup_complete()
        
        return result
    
    @router.get("/health")
    async def health_summary():
        """Get overall health status summary."""
        liveness = await registry.run_probe(ProbeType.LIVENESS)
        readiness = await registry.run_probe(ProbeType.READINESS)
        
        overall_status = HealthStatus.HEALTHY
        if liveness["status"] == HealthStatus.UNHEALTHY.value:
            overall_status = HealthStatus.UNHEALTHY
        elif readiness["status"] == HealthStatus.UNHEALTHY.value:
            overall_status = HealthStatus.UNHEALTHY
        elif liveness["status"] == HealthStatus.DEGRADED.value or \
             readiness["status"] == HealthStatus.DEGRADED.value:
            overall_status = HealthStatus.DEGRADED
        
        return {
            "status": overall_status.value,
            "timestamp": datetime.utcnow().isoformat(),
            "probes": {
                "liveness": liveness["status"],
                "readiness": readiness["status"],
            },
            "startup_complete": registry.is_startup_complete(),
        }
    
    return router


# ============================================================================
# Convenience Functions
# ============================================================================

def register_health_check(
    name: str,
    check_func: Callable[[], Coroutine[Any, Any, HealthCheckResult]],
    probe_types: List[ProbeType] = None,
    critical: bool = False
) -> None:
    """Convenience function to register a health check."""
    get_health_registry().register(name, check_func, probe_types, critical)


def mark_startup_complete() -> None:
    """Convenience function to mark startup complete."""
    get_health_registry().mark_startup_complete()


# ============================================================================
# Exports
# ============================================================================

__all__ = [
    # Enums
    'HealthStatus',
    'ProbeType',
    
    # Classes
    'HealthCheckResult',
    'HealthConfig',
    'HealthCheck',
    'HealthRegistry',
    
    # Functions
    'get_health_registry',
    'create_health_router',
    'register_health_check',
    'mark_startup_complete',
    
    # Built-in checks
    'check_basic_liveness',
    'check_startup_status',
    'create_database_check',
    'create_redis_check',
    'create_memory_check',
    'create_disk_check',
]
