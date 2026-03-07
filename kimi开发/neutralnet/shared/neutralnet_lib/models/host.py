"""
Host and Endpoint models for node registration and discovery
"""

import uuid
from datetime import datetime
from typing import Optional

from sqlalchemy import (
    Column, String, Integer, Float, DateTime, ForeignKey, 
    Text, JSON, Enum, Index, Boolean
)
from sqlalchemy.dialects.postgresql import UUID, ARRAY
from sqlalchemy.orm import relationship

from .base import Base, TimestampMixin, UUIDMixin


class Host(Base, TimestampMixin):
    """Host entity - represents a node operator"""
    
    __tablename__ = "hosts"
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    host_name = Column(String(255), nullable=False)
    host_type = Column(String(50), nullable=False)  # "individual", "organization"
    
    # Identity
    public_key = Column(Text, nullable=False)
    wallet_address = Column(String(255), nullable=True)
    
    # Contact info
    email = Column(String(255), nullable=True)
    notification_endpoint = Column(String(512), nullable=True)
    
    # Staking info
    staked_amount = Column(Float, default=0.0)
    locked_amount = Column(Float, default=0.0)
    stake_locked_until = Column(DateTime(timezone=True), nullable=True)
    
    # Reputation
    reputation_score = Column(Float, default=50.0)
    total_sessions = Column(Integer, default=0)
    successful_sessions = Column(Integer, default=0)
    failed_sessions = Column(Integer, default=0)
    appeal_cases = Column(Integer, default=0)
    successful_appeals = Column(Integer, default=0)
    
    # Status
    status = Column(String(20), default="active")  # "active", "suspended", "banned"
    suspended_until = Column(DateTime(timezone=True), nullable=True)
    suspension_reason = Column(Text, nullable=True)
    
    # Metadata
    metadata = Column(JSON, default=dict)
    
    # Relationships
    endpoints = relationship("Endpoint", back_populates="host", cascade="all, delete-orphan")
    
    # Indexes
    __table_args__ = (
        Index('idx_host_wallet', 'wallet_address'),
        Index('idx_host_status', 'status'),
        Index('idx_host_reputation', 'reputation_score'),
    )
    
    def __repr__(self) -> str:
        return f"<Host(id={self.id}, name={self.host_name}, status={self.status})>"


class Endpoint(Base, TimestampMixin):
    """Endpoint entity - represents a service node (relay, exit, SHA)"""
    
    __tablename__ = "endpoints"
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    endpoint_id = Column(String(64), unique=True, nullable=False, index=True)
    name = Column(String(255), nullable=False)
    
    # Type and tier
    node_type = Column(String(20), nullable=False)  # "relay", "exit", "sha_api"
    tier = Column(String(10), nullable=False)  # "L0", "L1", "L2"
    region = Column(String(20), nullable=False)
    
    # Network addresses
    grpc_address = Column(String(512), nullable=False)
    http_address = Column(String(512), nullable=True)
    health_check_url = Column(String(512), nullable=True)
    
    # Capabilities
    supported_models = Column(ARRAY(String), default=list)
    max_concurrent_sessions = Column(Integer, default=100)
    max_tokens_per_minute = Column(Integer, default=100000)
    supports_streaming = Column(Boolean, default=True)
    supports_batch = Column(Boolean, default=False)
    features = Column(JSON, default=dict)
    
    # Pricing (in NC)
    seat_fee_nc = Column(Float, default=0.0)
    per_call_nc = Column(Float, default=0.0)
    per_token_nc = Column(Float, default=0.0)
    per_kb_nc = Column(Float, default=0.0)
    
    # SLA metrics
    availability = Column(Float, default=99.0)
    p95_latency_ms = Column(Integer, default=200)
    appeal_success_rate = Column(Float, default=1.0)
    recovery_time_s = Column(Integer, default=60)
    dispute_rate = Column(Float, default=0.0)
    
    # Health status
    health_status = Column(String(20), default="healthy")  # "healthy", "degraded", "unhealthy", "offline"
    health_changed_at = Column(DateTime(timezone=True), nullable=True)
    last_heartbeat = Column(DateTime(timezone=True), nullable=True)
    consecutive_failures = Column(Integer, default=0)
    
    # Current load
    active_sessions = Column(Integer, default=0)
    cpu_usage = Column(Float, default=0.0)
    memory_usage = Column(Float, default=0.0)
    
    # Version info
    version = Column(String(50), default="1.0.0")
    protocol_version = Column(String(20), default="v23")
    
    # Labels for filtering
    labels = Column(JSON, default=dict)
    
    # Foreign keys
    host_id = Column(UUID(as_uuid=True), ForeignKey("hosts.id"), nullable=False)
    
    # Relationships
    host = relationship("Host", back_populates="endpoints")
    
    # Indexes
    __table_args__ = (
        Index('idx_endpoint_type', 'node_type'),
        Index('idx_endpoint_tier', 'tier'),
        Index('idx_endpoint_region', 'region'),
        Index('idx_endpoint_health', 'health_status'),
        Index('idx_endpoint_host', 'host_id'),
        Index('idx_endpoint_heartbeat', 'last_heartbeat'),
    )
    
    def __repr__(self) -> str:
        return f"<Endpoint(id={self.endpoint_id}, type={self.node_type}, health={self.health_status})>"
    
    def is_healthy(self) -> bool:
        """Check if endpoint is healthy"""
        return self.health_status == "healthy"
    
    def can_accept_sessions(self) -> bool:
        """Check if endpoint can accept new sessions"""
        return (
            self.is_healthy() and
            self.active_sessions < self.max_concurrent_sessions
        )
    
    def calculate_score(self, weights: dict) -> float:
        """Calculate routing score based on weights"""
        score = 0.0
        
        if "reputation" in weights and self.host:
            score += (self.host.reputation_score / 100.0) * weights["reputation"]
        
        if "latency" in weights:
            # Lower latency = higher score
            latency_score = max(0, 1.0 - (self.p95_latency_ms / 1000.0))
            score += latency_score * weights["latency"]
        
        if "price" in weights:
            # Lower price = higher score (normalize against max price)
            price_score = max(0, 1.0 - (self.per_call_nc / 100.0))
            score += price_score * weights["price"]
        
        if "availability" in weights:
            score += (self.availability / 100.0) * weights["availability"]
        
        return score
