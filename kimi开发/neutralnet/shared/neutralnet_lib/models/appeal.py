"""
AppealCase model for dispute resolution
"""

import uuid
from datetime import datetime
from typing import Optional

from sqlalchemy import (
    Column, String, Integer, Float, DateTime, ForeignKey, 
    Text, JSON, Index
)
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import relationship

from .base import Base, TimestampMixin


class AppealCase(Base, TimestampMixin):
    """Appeal case - tracks dispute resolution workflow"""
    
    __tablename__ = "appeal_cases"
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    case_id = Column(String(64), unique=True, nullable=False, index=True)
    
    # Related entities
    session_id = Column(String(64), nullable=False, index=True)
    client_id = Column(String(64), nullable=False, index=True)
    host_id = Column(String(64), nullable=False, index=True)
    
    # Appeal type
    appeal_type = Column(String(50), nullable=False)
    # Types: service_failure, overcharge, incorrect_result, unauthorized_access, other
    
    # Current status
    status = Column(String(30), default="submitted")
    # Statuses: submitted, under_review, evidence_requested, resolved, rejected, escalated, closed
    
    # Appeal details
    subject = Column(String(255), nullable=False)
    description = Column(Text, nullable=False)
    evidence = Column(JSON, default=list)  # List of evidence references
    
    # Financial impact
    claimed_amount_nc = Column(Float, default=0.0)
    resolved_amount_nc = Column(Float, nullable=True)
    
    # SLA tracking
    submitted_at = Column(DateTime(timezone=True), default=datetime.utcnow)
    sla_deadline = Column(DateTime(timezone=True), nullable=False)
    first_response_at = Column(DateTime(timezone=True), nullable=True)
    resolved_at = Column(DateTime(timezone=True), nullable=True)
    
    # Resolution
    resolution = Column(String(50), nullable=True)
    # Resolutions: upheld, rejected, partially_upheld, withdrawn
    resolution_notes = Column(Text, nullable=True)
    
    # Assigned reviewer
    reviewer_id = Column(String(64), nullable=True)
    reviewed_at = Column(DateTime(timezone=True), nullable=True)
    
    # Penalties applied
    client_penalty_nc = Column(Float, default=0.0)
    host_penalty_nc = Column(Float, default=0.0)
    
    # Reputation impact
    client_reputation_impact = Column(Float, default=0.0)
    host_reputation_impact = Column(Float, default=0.0)
    
    # Related ledger entries
    payout_entry_id = Column(String(64), nullable=True)
    penalty_entry_id = Column(String(64), nullable=True)
    
    # Metadata
    metadata = Column(JSON, default=dict)
    
    # Indexes
    __table_args__ = (
        Index('idx_appeal_status', 'status'),
        Index('idx_appeal_session', 'session_id'),
        Index('idx_appeal_client', 'client_id'),
        Index('idx_appeal_host', 'host_id'),
        Index('idx_appeal_sla', 'sla_deadline'),
        Index('idx_appeal_submitted', 'submitted_at'),
    )
    
    def __repr__(self) -> str:
        return f"<AppealCase(id={self.case_id}, status={self.status}, type={self.appeal_type})>"
    
    def is_open(self) -> bool:
        """Check if case is still open"""
        return self.status not in ["resolved", "rejected", "withdrawn", "closed"]
    
    def is_overdue(self) -> bool:
        """Check if SLA deadline has passed"""
        if self.sla_deadline:
            return datetime.utcnow() > self.sla_deadline
        return False
    
    def get_sla_hours_remaining(self) -> float:
        """Get remaining SLA hours"""
        if self.sla_deadline:
            remaining = self.sla_deadline - datetime.utcnow()
            return remaining.total_seconds() / 3600.0
        return 0.0
    
    def calculate_penalty(self) -> dict:
        """Calculate penalties based on resolution"""
        penalties = {
            "client_penalty_nc": self.client_penalty_nc,
            "host_penalty_nc": self.host_penalty_nc,
        }
        
        if self.resolution == "upheld":
            # Host was at fault
            penalties["host_penalty_nc"] = self.claimed_amount_nc * 0.1  # 10% penalty
        elif self.resolution == "rejected":
            # Client filed frivolous appeal
            penalties["client_penalty_nc"] = self.claimed_amount_nc * 0.05  # 5% penalty
        
        return penalties


class AppealComment(Base, TimestampMixin):
    """Comments on appeal cases"""
    
    __tablename__ = "appeal_comments"
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    
    # References
    case_id = Column(String(64), ForeignKey("appeal_cases.case_id"), nullable=False)
    author_id = Column(String(64), nullable=False)
    author_type = Column(String(20), nullable=False)  # "client", "host", "reviewer", "system"
    
    # Content
    content = Column(Text, nullable=False)
    is_internal = Column(String(1), default='N')  # Internal notes not visible to parties
    
    # Timestamps
    created_at = Column(DateTime(timezone=True), default=datetime.utcnow)
    
    # Indexes
    __table_args__ = (
        Index('idx_comment_case', 'case_id'),
        Index('idx_comment_author', 'author_id'),
        Index('idx_comment_created', 'created_at'),
    )
    
    def __repr__(self) -> str:
        return f"<AppealComment(case={self.case_id}, author={self.author_id})>"


class AppealEvidence(Base, TimestampMixin):
    """Evidence attached to appeal cases"""
    
    __tablename__ = "appeal_evidence"
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    evidence_id = Column(String(64), unique=True, nullable=False, index=True)
    
    # References
    case_id = Column(String(64), ForeignKey("appeal_cases.case_id"), nullable=False)
    submitted_by = Column(String(64), nullable=False)
    
    # Evidence details
    evidence_type = Column(String(50), nullable=False)
    # Types: log, screenshot, transaction_record, communication, technical_report, other
    
    description = Column(Text, nullable=True)
    file_ref = Column(String(512), nullable=True)  # Reference to file storage
    file_hash = Column(String(128), nullable=True)  # Hash for integrity
    
    # Content (for small text evidence)
    content = Column(Text, nullable=True)
    
    # Timestamps
    submitted_at = Column(DateTime(timezone=True), default=datetime.utcnow)
    
    # Indexes
    __table_args__ = (
        Index('idx_evidence_case', 'case_id'),
        Index('idx_evidence_type', 'evidence_type'),
    )
    
    def __repr__(self) -> str:
        return f"<AppealEvidence(id={self.evidence_id}, case={self.case_id}, type={self.evidence_type})>"
