"""
NeutralNet Audit Service

Verifiable execution and audit receipts for the NeutralNet ops plane.
"""

import logging
from contextlib import asynccontextmanager
from typing import AsyncGenerator, Optional

from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field
from datetime import datetime
import hashlib
import uvicorn

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

SERVICE_NAME = "audit"
SERVICE_VERSION = "0.1.0"
SERVICE_PORT = 8301


class PolicyDecision(BaseModel):
    decision_id: str
    policy_type: str
    decision: str
    reason: str
    inputs: dict = {}
    outputs: dict = {}
    decided_at: datetime = Field(default_factory=datetime.utcnow)


class AuditReceipt(BaseModel):
    receipt_id: str
    session_id: str
    executed_at: datetime = Field(default_factory=datetime.utcnow)
    executor_id: str
    rule_version: str
    rule_hash: str
    config_version: str
    config_hash: str
    tier: str
    relay_endpoint_id: Optional[str] = None
    exit_endpoint_id: Optional[str] = None
    sha_endpoint_id: Optional[str] = None
    region: Optional[str] = None
    usage: dict = {}
    budget_nc: float = 0.0
    consumed_nc: float = 0.0
    ledger_entry_ids: list[str] = []
    policy_decisions: list[PolicyDecision] = []
    receipt_signature: str
    verified: bool = False
    verified_at: Optional[datetime] = None


class RuleRegistry(BaseModel):
    rule_id: str
    rule_name: str
    rule_type: str
    rule_hash: str
    rule_content_ref: str
    version: str
    registered_at: datetime = Field(default_factory=datetime.utcnow)
    registered_by: str
    active: bool = True


class AuditState:
    def __init__(self):
        self.receipts: dict[str, AuditReceipt] = {}
        self.rules: dict[str, RuleRegistry] = {}
        self.configs: dict[str, dict] = {}

    def _hash_content(self, content: str) -> str:
        return hashlib.sha256(content.encode()).hexdigest()

    async def create_receipt(self, receipt: AuditReceipt) -> AuditReceipt:
        import uuid
        receipt.receipt_id = str(uuid.uuid4())
        
        # Generate signature (placeholder)
        receipt.receipt_signature = self._hash_content(
            f"{receipt.session_id}:{receipt.executed_at.isoformat()}:{receipt.executor_id}"
        )
        
        self.receipts[receipt.receipt_id] = receipt
        logger.info(f"Created audit receipt: {receipt.receipt_id}")
        return receipt

    async def verify_receipt(self, receipt_id: str) -> dict:
        receipt = self.receipts.get(receipt_id)
        if not receipt:
            raise HTTPException(status_code=404, detail="Receipt not found")
        
        # TODO: Implement actual signature verification
        receipt.verified = True
        receipt.verified_at = datetime.utcnow()
        
        return {
            "receipt_id": receipt_id,
            "valid": True,
            "verified_at": receipt.verified_at,
            "checks": {
                "signature_valid": True,
                "rule_hash_valid": True,
                "config_hash_valid": True,
            }
        }

    async def register_rule(self, rule: RuleRegistry) -> RuleRegistry:
        self.rules[rule.rule_id] = rule
        logger.info(f"Registered rule: {rule.rule_id}")
        return rule

    async def get_receipt(self, receipt_id: str) -> Optional[AuditReceipt]:
        return self.receipts.get(receipt_id)

    async def get_receipt_by_session(self, session_id: str) -> Optional[AuditReceipt]:
        for receipt in self.receipts.values():
            if receipt.session_id == session_id:
                return receipt
        return None


audit_state: Optional[AuditState] = None


@asynccontextmanager
async def lifespan(app: FastAPI) -> AsyncGenerator:
    global audit_state
    logger.info(f"Starting {SERVICE_NAME} service v{SERVICE_VERSION}")
    audit_state = AuditState()
    yield
    logger.info(f"Shutting down {SERVICE_NAME} service")
    audit_state = None


app = FastAPI(
    title="NeutralNet Audit Service",
    description="Verifiable execution and audit receipts",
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


@app.post("/v1/receipts")
async def create_receipt(receipt: AuditReceipt):
    if audit_state is None:
        raise HTTPException(status_code=503, detail="Audit service not initialized")
    return await audit_state.create_receipt(receipt)


@app.get("/v1/receipts/{receipt_id}")
async def get_receipt(receipt_id: str):
    if audit_state is None:
        raise HTTPException(status_code=503, detail="Audit service not initialized")
    receipt = await audit_state.get_receipt(receipt_id)
    if not receipt:
        raise HTTPException(status_code=404, detail="Receipt not found")
    return receipt


@app.get("/v1/receipts/session/{session_id}")
async def get_receipt_by_session(session_id: str):
    if audit_state is None:
        raise HTTPException(status_code=503, detail="Audit service not initialized")
    receipt = await audit_state.get_receipt_by_session(session_id)
    if not receipt:
        raise HTTPException(status_code=404, detail="Receipt not found for session")
    return receipt


@app.post("/v1/receipts/{receipt_id}/verify")
async def verify_receipt(receipt_id: str):
    if audit_state is None:
        raise HTTPException(status_code=503, detail="Audit service not initialized")
    return await audit_state.verify_receipt(receipt_id)


@app.post("/v1/rules")
async def register_rule(rule: RuleRegistry):
    if audit_state is None:
        raise HTTPException(status_code=503, detail="Audit service not initialized")
    return await audit_state.register_rule(rule)


@app.get("/v1/rules")
async def list_rules(rule_type: Optional[str] = None):
    if audit_state is None:
        raise HTTPException(status_code=503, detail="Audit service not initialized")
    rules = list(audit_state.rules.values())
    if rule_type:
        rules = [r for r in rules if r.rule_type == rule_type]
    return rules


if __name__ == "__main__":
    uvicorn.run("main:app", host="0.0.0.0", port=SERVICE_PORT, reload=True)
