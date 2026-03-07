"""
NeutralNet Policy Service

Policy configuration and management for the NeutralNet control plane.
"""

import copy
import logging
import uuid
from contextlib import asynccontextmanager
from typing import Any, AsyncGenerator, Optional

from fastapi import FastAPI, HTTPException, Request
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field
from datetime import datetime
import uvicorn

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

SERVICE_NAME = "policy"
SERVICE_VERSION = "0.1.0"
SERVICE_PORT = 8003


class PolicyConfig(BaseModel):
    policy_id: str
    name: str
    policy_type: str  # "routing", "economic", "risk", "circuit_breaker"
    config: dict[str, Any]
    version: str
    created_at: datetime = Field(default_factory=datetime.utcnow)
    updated_at: datetime = Field(default_factory=datetime.utcnow)
    created_by: str
    active: bool = True


class PolicyUpdateRequest(BaseModel):
    config: dict[str, Any]
    operator_id: str
    reason: str = "policy_update"


class PolicyRollbackRequest(BaseModel):
    target_version: str
    operator_id: str
    reason: str = "policy_rollback"


class PolicyState:
    def __init__(self):
        self.policies: dict[str, PolicyConfig] = {}
        self.default_policies: dict[str, str] = {}
        self.policy_history: dict[str, list[dict[str, Any]]] = {}
        self.audit_logs: list[dict[str, Any]] = []

    @staticmethod
    def _next_version(current_version: str) -> str:
        if current_version.startswith("v") and current_version[1:].isdigit():
            return f"v{int(current_version[1:]) + 1}"
        return f"{current_version}-next"

    @staticmethod
    def _snapshot(version: str, config: dict[str, Any], changed_by: str, reason: str) -> dict[str, Any]:
        return {
            "version": version,
            "config": copy.deepcopy(config),
            "changed_at": datetime.utcnow().isoformat(),
            "changed_by": changed_by,
            "reason": reason,
        }

    def _append_audit_log(
        self,
        policy_id: str,
        operation_type: str,
        operator_id: str,
        old_value: dict[str, Any],
        new_value: dict[str, Any],
        reason: str,
        ip_address: str,
    ) -> dict[str, Any]:
        entry = {
            "log_id": str(uuid.uuid4()),
            "policy_id": policy_id,
            "operation_type": operation_type,
            "operator_id": operator_id,
            "timestamp": datetime.utcnow().isoformat(),
            "old_value": copy.deepcopy(old_value),
            "new_value": copy.deepcopy(new_value),
            "reason": reason,
            "ip_address": ip_address,
        }
        self.audit_logs.append(entry)
        return entry

    async def create_policy(self, policy: PolicyConfig) -> PolicyConfig:
        self.policies[policy.policy_id] = policy
        self.policy_history[policy.policy_id] = [
            self._snapshot(policy.version, policy.config, policy.created_by, "create_policy")
        ]
        logger.info(f"Created policy: {policy.policy_id}")
        return policy

    async def get_policy(self, policy_id: str) -> Optional[PolicyConfig]:
        return self.policies.get(policy_id)

    async def update_policy(
        self,
        policy_id: str,
        config: dict[str, Any],
        operator_id: str,
        reason: str,
        ip_address: str,
    ) -> tuple[PolicyConfig, dict[str, Any]]:
        if policy_id not in self.policies:
            raise HTTPException(status_code=404, detail="Policy not found")

        policy = self.policies[policy_id]
        old_config = copy.deepcopy(policy.config)
        policy.config.update(config)
        policy.version = self._next_version(policy.version)
        policy.updated_at = datetime.utcnow()

        self.policy_history.setdefault(policy_id, []).append(
            self._snapshot(policy.version, policy.config, operator_id, reason)
        )
        audit_entry = self._append_audit_log(
            policy_id=policy_id,
            operation_type="update",
            operator_id=operator_id,
            old_value=old_config,
            new_value=policy.config,
            reason=reason,
            ip_address=ip_address,
        )
        logger.info(f"Updated policy: {policy_id}")
        return policy, audit_entry

    async def list_policies(self, policy_type: Optional[str] = None) -> list[PolicyConfig]:
        policies = list(self.policies.values())
        if policy_type:
            policies = [p for p in policies if p.policy_type == policy_type]
        return policies

    async def get_policy_history(self, policy_id: str) -> list[dict[str, Any]]:
        if policy_id not in self.policies:
            raise HTTPException(status_code=404, detail="Policy not found")
        return self.policy_history.get(policy_id, [])

    async def list_audit_logs(
        self,
        policy_id: Optional[str] = None,
        offset: int = 0,
        limit: int = 100,
    ) -> dict[str, Any]:
        logs = self.audit_logs
        if policy_id:
            logs = [entry for entry in logs if entry["policy_id"] == policy_id]
        total = len(logs)
        return {
            "total": total,
            "offset": offset,
            "limit": limit,
            "logs": logs[offset: offset + limit],
        }

    async def rollback_policy(
        self,
        policy_id: str,
        target_version: str,
        operator_id: str,
        reason: str,
        ip_address: str,
    ) -> tuple[PolicyConfig, dict[str, Any]]:
        if policy_id not in self.policies:
            raise HTTPException(status_code=404, detail="Policy not found")

        target_snapshot = None
        for snapshot in self.policy_history.get(policy_id, []):
            if snapshot["version"] == target_version:
                target_snapshot = snapshot
                break

        if target_snapshot is None:
            raise HTTPException(status_code=404, detail="Target version not found")

        policy = self.policies[policy_id]
        old_config = copy.deepcopy(policy.config)
        policy.config = copy.deepcopy(target_snapshot["config"])
        policy.version = target_snapshot["version"]
        policy.updated_at = datetime.utcnow()

        self.policy_history.setdefault(policy_id, []).append(
            self._snapshot(policy.version, policy.config, operator_id, reason)
        )
        audit_entry = self._append_audit_log(
            policy_id=policy_id,
            operation_type="rollback",
            operator_id=operator_id,
            old_value=old_config,
            new_value=policy.config,
            reason=reason,
            ip_address=ip_address,
        )
        logger.info(f"Rolled back policy: {policy_id} -> {target_version}")
        return policy, audit_entry


policy_state: Optional[PolicyState] = None


@asynccontextmanager
async def lifespan(app: FastAPI) -> AsyncGenerator:
    global policy_state
    logger.info(f"Starting {SERVICE_NAME} service v{SERVICE_VERSION}")
    policy_state = PolicyState()
    yield
    logger.info(f"Shutting down {SERVICE_NAME} service")
    policy_state = None


app = FastAPI(
    title="NeutralNet Policy Service",
    description="Policy configuration and management",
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


@app.post("/v1/policies")
async def create_policy(policy: PolicyConfig):
    if policy_state is None:
        raise HTTPException(status_code=503, detail="Policy service not initialized")
    return await policy_state.create_policy(policy)


@app.get("/v1/policies/{policy_id}")
async def get_policy(policy_id: str):
    if policy_state is None:
        raise HTTPException(status_code=503, detail="Policy service not initialized")
    policy = await policy_state.get_policy(policy_id)
    if not policy:
        raise HTTPException(status_code=404, detail="Policy not found")
    return policy


@app.patch("/v1/policies/{policy_id}")
async def update_policy(policy_id: str, payload: PolicyUpdateRequest, request: Request):
    if policy_state is None:
        raise HTTPException(status_code=503, detail="Policy service not initialized")
    policy, audit = await policy_state.update_policy(
        policy_id=policy_id,
        config=payload.config,
        operator_id=payload.operator_id,
        reason=payload.reason,
        ip_address=request.client.host if request.client else "unknown",
    )
    return {"policy": policy, "audit": audit}


@app.get("/v1/policies")
async def list_policies(policy_type: Optional[str] = None):
    if policy_state is None:
        raise HTTPException(status_code=503, detail="Policy service not initialized")
    return await policy_state.list_policies(policy_type)


@app.get("/v1/policies/{policy_id}/history")
async def get_policy_history(policy_id: str):
    if policy_state is None:
        raise HTTPException(status_code=503, detail="Policy service not initialized")
    versions = await policy_state.get_policy_history(policy_id)
    return {
        "policy_id": policy_id,
        "total_versions": len(versions),
        "versions": versions,
    }


@app.post("/v1/policies/{policy_id}/rollback")
async def rollback_policy(policy_id: str, payload: PolicyRollbackRequest, request: Request):
    if policy_state is None:
        raise HTTPException(status_code=503, detail="Policy service not initialized")
    policy, audit = await policy_state.rollback_policy(
        policy_id=policy_id,
        target_version=payload.target_version,
        operator_id=payload.operator_id,
        reason=payload.reason,
        ip_address=request.client.host if request.client else "unknown",
    )
    return {"policy": policy, "audit": audit}


@app.get("/v1/audit/logs")
async def list_audit_logs(policy_id: Optional[str] = None, offset: int = 0, limit: int = 100):
    if policy_state is None:
        raise HTTPException(status_code=503, detail="Policy service not initialized")
    return await policy_state.list_audit_logs(policy_id=policy_id, offset=offset, limit=limit)


if __name__ == "__main__":
    uvicorn.run("main:app", host="0.0.0.0", port=SERVICE_PORT, reload=True)
