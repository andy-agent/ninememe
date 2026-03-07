"""
AuditReceipt model for verifiable execution
"""

import uuid
from datetime import datetime
from typing import Optional

from sqlalchemy import (
    Column, String, Integer, Float, DateTime, ForeignKey, 
    Text, JSON, Index, LargeBinary
)
from sqlalchemy.dialects.postgresql import UUID, ARRAY
from sqlalchemy.orm import relationship

from .base import Base, TimestampMixin


class AuditReceipt(Base, TimestampMixin):
    """Audit receipt - verifiable proof of execution"""
    
    __tablename__ = "audit_receipts"
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    receipt_id = Column(String(64), unique=True, nullable=False, index=True)
    
    # Session reference
    session_id = Column(String(64), nullable=False, index=True)
    
    # Execution context
    executed_at = Column(DateTime(timezone=True), nullable=False)
    executor_id = Column(String(64), nullable=False)
    
    # Rule version
    rule_version = Column(String(50), nullable=False)
    rule_hash = Column(String(128), nullable=False)
    
    # Configuration signature
    config_version = Column(String(50), nullable=False)
    config_hash = Column(String(128), nullable=False)
    config_signature = Column(Text, nullable=True)
    
    # Session data
    tier = Column(String(10), nullable=False)
    relay_endpoint_id = Column(String(64), nullable=True)
    exit_endpoint_id = Column(String(64), nullable=True)
    sha_endpoint_id = Column(String(64), nullable=True)
    region = Column(String(20), nullable=True)
    
    # Usage metrics
    input_tokens = Column(Integer, default=0)
    output_tokens = Column(Integer, default=0)
    total_bytes = Column(Integer, default=0)
    duration_ms = Column(Integer, default=0)
    cost_nc = Column(Float, default=0.0)
    
    # Economic data
    budget_nc = Column(Float, default=0.0)
    consumed_nc = Column(Float, default=0.0)
    ledger_entry_ids = Column(ARRAY(String), default=list)
    
    # Policy decisions (stored as JSON)
    policy_decisions = Column(JSON, default=list)
    # Format: [{decision_id, policy_type, decision, reason, inputs, outputs, decided_at}]
    
    # Evidence
    execution_proof = Column(Text, nullable=True)
    evidence = Column(JSON, default=dict)
    
    # Receipt signature
    receipt_signature = Column(Text, nullable=False)
    
    # Verification
    verified = Column(String(1), default='N')
    verified_at = Column(DateTime(timezone=True), nullable=True)
    verification_details = Column(JSON, nullable=True)
    
    # Indexes
    __table_args__ = (
        Index('idx_receipt_session', 'session_id'),
        Index('idx_receipt_executor', 'executor_id'),
        Index('idx_receipt_executed', 'executed_at'),
        Index('idx_receipt_rule', 'rule_version'),
        Index('idx_receipt_config', 'config_version'),
        Index('idx_receipt_verified', 'verified'),
    )
    
    def __repr__(self) -> str:
        return f"<AuditReceipt(id={self.receipt_id}, session={self.session_id}, verified={self.verified})>"
    
    def is_verified(self) -> bool:
        """Check if receipt is verified"""
        return self.verified == 'Y'
    
    def to_verification_dict(self) -> dict:
        """Convert receipt to dictionary for verification"""
        return {
            "receipt_id": self.receipt_id,
            "session_id": self.session_id,
            "executed_at": self.executed_at.isoformat() if self.executed_at else None,
            "executor_id": self.executor_id,
            "rule_version": self.rule_version,
            "rule_hash": self.rule_hash,
            "config_version": self.config_version,
            "config_hash": self.config_hash,
            "tier": self.tier,
            "usage": {
                "input_tokens": self.input_tokens,
                "output_tokens": self.output_tokens,
                "total_bytes": self.total_bytes,
                "duration_ms": self.duration_ms,
                "cost_nc": self.cost_nc,
            },
            "budget_nc": self.budget_nc,
            "consumed_nc": self.consumed_nc,
            "policy_decisions": self.policy_decisions,
            "receipt_signature": self.receipt_signature,
        }


class RuleRegistry(Base, TimestampMixin):
    """Rule registry - tracks all active and historical rules"""
    
    __tablename__ = "rule_registry"
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    rule_id = Column(String(64), unique=True, nullable=False, index=True)
    
    # Rule details
    rule_name = Column(String(255), nullable=False)
    rule_type = Column(String(50), nullable=False)
    # Types: routing, economic, risk, circuit_breaker, sla
    
    rule_hash = Column(String(128), nullable=False)
    rule_content_ref = Column(String(512), nullable=False)  # Reference to rule storage
    version = Column(String(50), nullable=False)
    
    # Registration
    registered_at = Column(DateTime(timezone=True), default=datetime.utcnow)
    registered_by = Column(String(64), nullable=False)
    signature = Column(Text, nullable=True)
    
    # Status
    active = Column(String(1), default='Y')
    activated_at = Column(DateTime(timezone=True), nullable=True)
    deactivated_at = Column(DateTime(timezone=True), nullable=True)
    
    # Description
    description = Column(Text, nullable=True)
    
    # Indexes
    __table_args__ = (
        Index('idx_rule_type', 'rule_type'),
        Index('idx_rule_active', 'active'),
        Index('idx_rule_version', 'version'),
    )
    
    def __repr__(self) -> str:
        return f"<RuleRegistry(id={self.rule_id}, type={self.rule_type}, version={self.version})>"
    
    def is_active(self) -> bool:
        """Check if rule is active"""
        return self.active == 'Y'


class ConfigVersion(Base, TimestampMixin):
    """Configuration version tracking"""
    
    __tablename__ = "config_versions"
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    config_id = Column(String(64), unique=True, nullable=False, index=True)
    
    # Config details
    config_type = Column(String(50), nullable=False)
    # Types: routing, economic, risk, circuit_breaker, sla, staking
    
    version = Column(String(50), nullable=False)
    config_hash = Column(String(128), nullable=False)
    config_content_ref = Column(String(512), nullable=False)
    
    # Creation
    created_at = Column(DateTime(timezone=True), default=datetime.utcnow)
    created_by = Column(String(64), nullable=False)
    signature = Column(Text, nullable=True)
    
    # Activation
    active = Column(String(1), default='N')
    activated_at = Column(DateTime(timezone=True), nullable=True)
    
    # Change description
    change_description = Column(Text, nullable=True)
    
    # Indexes
    __table_args__ = (
        Index('idx_config_type', 'config_type'),
        Index('idx_config_active', 'active'),
        Index('idx_config_version', 'version'),
    )
    
    def __repr__(self) -> str:
        return f"<ConfigVersion(id={self.config_id}, type={self.config_type}, version={self.version})>"
    
    def is_active(self) -> bool:
        """Check if config is active"""
        return self.active == 'Y'


class ProbeRecord(Base, TimestampMixin):
    """Sampling probe records"""
    
    __tablename__ = "probe_records"
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    probe_id = Column(String(64), unique=True, nullable=False, index=True)
    
    # Session reference
    session_id = Column(String(64), nullable=False, index=True)
    
    # Probe details
    probe_type = Column(String(50), nullable=False)
    # Types: request, response, decision, routing, economic
    
    # Sampled data (may be truncated)
    sampled_data = Column(JSON, nullable=True)
    data_hash = Column(String(128), nullable=True)
    
    # Sampling context
    sampling_rate = Column(Float, default=0.01)  # 1% default
    sampling_reason = Column(String(100), nullable=True)
    # Reasons: random, high_value, error, suspicious, manual
    
    # Probed by
    probed_at = Column(DateTime(timezone=True), default=datetime.utcnow)
    probed_by = Column(String(64), nullable=False)
    
    # Indexes
    __table_args__ = (
        Index('idx_probe_session', 'session_id'),
        Index('idx_probe_type', 'probe_type'),
        Index('idx_probe_time', 'probed_at'),
    )
    
    def __repr__(self) -> str:
        return f"<ProbeRecord(id={self.probe_id}, session={self.session_id}, type={self.probe_type})>"


class CircuitBreakerEvent(Base, TimestampMixin):
    """Circuit breaker event tracking"""
    
    __tablename__ = "circuit_breaker_events"
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    event_id = Column(String(64), unique=True, nullable=False, index=True)
    
    # Circuit details
    circuit_id = Column(String(128), nullable=False, index=True)
    # Format: "endpoint:{id}", "region:{code}", "client:{id}", "global"
    
    # Level
    level = Column(Integer, nullable=False)
    # Levels: 1=throttle, 2=reset, 3=isolate
    
    # Trigger
    trigger_reason = Column(Text, nullable=False)
    metrics = Column(JSON, default=dict)
    # Metrics: error_rate, latency_p95, request_count, failure_count
    
    # Timing
    triggered_at = Column(DateTime(timezone=True), default=datetime.utcnow)
    triggered_by = Column(String(64), nullable=False)
    
    # Resolution
    resolved = Column(String(1), default='N')
    resolved_at = Column(DateTime(timezone=True), nullable=True)
    resolution = Column(Text, nullable=True)
    resolved_by = Column(String(64), nullable=True)
    
    # Indexes
    __table_args__ = (
        Index('idx_circuit_circuit', 'circuit_id'),
        Index('idx_circuit_level', 'level'),
        Index('idx_circuit_resolved', 'resolved'),
        Index('idx_circuit_triggered', 'triggered_at'),
    )
    
    def __repr__(self) -> str:
        return f"<CircuitBreakerEvent(id={self.event_id}, circuit={self.circuit_id}, level={self.level})>"
    
    def is_resolved(self) -> bool:
        """Check if event is resolved"""
        return self.resolved == 'Y'
    
    def get_duration_seconds(self) -> Optional[float]:
        """Get event duration in seconds"""
        if self.resolved_at and self.triggered_at:
            return (self.resolved_at - self.triggered_at).total_seconds()
        return None
