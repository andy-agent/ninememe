"""
Session and StateTransition models for session lifecycle management
"""

import uuid
from datetime import datetime
from typing import Optional, List

from sqlalchemy import (
    Column, String, Integer, Float, DateTime, ForeignKey, 
    Text, JSON, Index
)
from sqlalchemy.dialects.postgresql import UUID, ARRAY
from sqlalchemy.orm import relationship

from .base import Base, TimestampMixin


class Session(Base, TimestampMixin):
    """Session entity - represents a complete call lifecycle"""
    
    __tablename__ = "sessions"
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    session_id = Column(String(64), unique=True, nullable=False, index=True)
    
    # State (must follow state machine)
    state = Column(String(30), nullable=False, default="NEW")
    # States: NEW, DISCOVERED, HANDSHAKE_PENDING, ESTABLISHED, RUNNING, SETTLING, CLOSED, FAILED
    
    # Tier
    tier = Column(String(10), nullable=False)  # "L0", "L1", "L2"
    
    # Requirements
    needs_residential = Column(String(1), default='N')
    needs_sha = Column(String(1), default='N')
    target_region = Column(String(20), nullable=True)
    model_family = Column(String(50), nullable=True)
    latency_budget_ms = Column(Integer, default=1000)
    
    # Client info
    client_id = Column(String(64), nullable=False, index=True)
    agent_id = Column(String(64), nullable=True)
    correlation_id = Column(String(64), nullable=True)
    
    # Endpoint assignments
    relay_endpoint_id = Column(String(64), nullable=True)
    exit_endpoint_id = Column(String(64), nullable=True)
    sha_endpoint_id = Column(String(64), nullable=True)
    
    # Economic data
    budget_nc = Column(Float, default=0.0)
    consumed_nc = Column(Float, default=0.0)
    remaining_nc = Column(Float, default=0.0)
    quota = Column(Float, default=0.0)
    
    # Budget signature
    budget_signature = Column(Text, nullable=True)
    budget_valid_until = Column(DateTime(timezone=True), nullable=True)
    
    # Usage metrics
    input_tokens = Column(Integer, default=0)
    output_tokens = Column(Integer, default=0)
    total_bytes = Column(Integer, default=0)
    duration_ms = Column(Integer, default=0)
    
    # Timing
    created_at = Column(DateTime(timezone=True), default=datetime.utcnow)
    expires_at = Column(DateTime(timezone=True), nullable=True)
    established_at = Column(DateTime(timezone=True), nullable=True)
    started_at = Column(DateTime(timezone=True), nullable=True)
    closed_at = Column(DateTime(timezone=True), nullable=True)
    
    # Close reason
    close_reason = Column(String(50), nullable=True)
    failure_reason = Column(Text, nullable=True)
    
    # Annotations
    annotations = Column(JSON, default=dict)
    labels = Column(JSON, default=dict)
    
    # Relationships
    state_transitions = relationship("StateTransition", back_populates="session", cascade="all, delete-orphan")
    
    # Indexes
    __table_args__ = (
        Index('idx_session_state', 'state'),
        Index('idx_session_client', 'client_id'),
        Index('idx_session_tier', 'tier'),
        Index('idx_session_created', 'created_at'),
        Index('idx_session_expires', 'expires_at'),
    )
    
    def __repr__(self) -> str:
        return f"<Session(id={self.session_id}, state={self.state}, tier={self.tier})>"
    
    def is_active(self) -> bool:
        """Check if session is still active"""
        return self.state not in ["CLOSED", "FAILED"]
    
    def can_transition_to(self, new_state: str) -> bool:
        """Check if transition to new_state is valid"""
        valid_transitions = {
            "NEW": ["DISCOVERED", "FAILED"],
            "DISCOVERED": ["HANDSHAKE_PENDING", "FAILED"],
            "HANDSHAKE_PENDING": ["ESTABLISHED", "FAILED"],
            "ESTABLISHED": ["RUNNING", "FAILED"],
            "RUNNING": ["SETTLING", "FAILED"],
            "SETTLING": ["CLOSED", "FAILED"],
            "CLOSED": [],  # Terminal state
            "FAILED": [],  # Terminal state
        }
        return new_state in valid_transitions.get(self.state, [])
    
    def get_usage_cost(self, pricing: dict) -> float:
        """Calculate usage cost based on pricing"""
        cost = 0.0
        
        if "per_call" in pricing:
            cost += pricing["per_call"]
        
        if "per_token" in pricing:
            total_tokens = self.input_tokens + self.output_tokens
            cost += total_tokens * pricing["per_token"]
        
        if "per_kb" in pricing:
            kb = self.total_bytes / 1024.0
            cost += kb * pricing["per_kb"]
        
        return cost


class StateTransition(Base, TimestampMixin):
    """State transition record for audit and replay"""
    
    __tablename__ = "state_transitions"
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    
    # Session reference
    session_id = Column(String(64), ForeignKey("sessions.session_id"), nullable=False)
    
    # Transition details
    from_state = Column(String(30), nullable=False)
    to_state = Column(String(30), nullable=False)
    event = Column(String(50), nullable=False)
    
    # Who/what triggered the transition
    triggered_by = Column(String(100), nullable=True)
    reason = Column(Text, nullable=True)
    
    # Context data
    context = Column(JSON, default=dict)
    
    # Timestamp
    transitioned_at = Column(DateTime(timezone=True), default=datetime.utcnow)
    
    # Relationships
    session = relationship("Session", back_populates="state_transitions")
    
    # Indexes
    __table_args__ = (
        Index('idx_transition_session', 'session_id'),
        Index('idx_transition_from', 'from_state'),
        Index('idx_transition_to', 'to_state'),
        Index('idx_transition_event', 'event'),
        Index('idx_transition_time', 'transitioned_at'),
    )
    
    def __repr__(self) -> str:
        return f"<StateTransition(session={self.session_id}, {self.from_state} -> {self.to_state})>"
    
    def to_dict(self) -> dict:
        """Convert transition to dictionary"""
        return {
            "session_id": self.session_id,
            "from_state": self.from_state,
            "to_state": self.to_state,
            "event": self.event,
            "triggered_by": self.triggered_by,
            "reason": self.reason,
            "context": self.context,
            "transitioned_at": self.transitioned_at.isoformat() if self.transitioned_at else None,
        }
