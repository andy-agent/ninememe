"""
Ledger, LedgerSnapshot, and WALEntry models for economic plane
"""

import uuid
from datetime import datetime
from typing import Optional

from sqlalchemy import (
    Column, String, Integer, Float, DateTime, ForeignKey, 
    Text, JSON, Index, LargeBinary
)
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import relationship

from .base import Base, TimestampMixin


class LedgerEntry(Base, TimestampMixin):
    """Ledger entry - records all economic transactions"""
    
    __tablename__ = "ledger_entries"
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    entry_id = Column(String(64), unique=True, nullable=False, index=True)
    
    # References
    session_id = Column(String(64), nullable=True, index=True)
    client_id = Column(String(64), nullable=False, index=True)
    host_id = Column(String(64), nullable=True, index=True)
    
    # Entry type
    entry_type = Column(String(30), nullable=False)
    # Types: usage, refund, penalty, reward, deposit, withdrawal, fee, risk_contribution, risk_payout
    
    # Status
    status = Column(String(20), default="pending")
    # Statuses: pending, confirmed, settled, disputed, reversed, failed
    
    # Amounts (in NC)
    amount_nc = Column(Float, nullable=False)
    fee_nc = Column(Float, default=0.0)
    net_amount_nc = Column(Float, default=0.0)
    
    # Token conversion (for settlement)
    amount_token = Column(Float, nullable=True)
    token_type = Column(String(20), nullable=True)  # "NEUT", "USDC", etc.
    exchange_rate = Column(Float, nullable=True)
    
    # Description
    description = Column(Text, nullable=True)
    metadata = Column(JSON, default=dict)
    
    # Signatures
    client_signature = Column(Text, nullable=True)
    host_signature = Column(Text, nullable=True)
    platform_signature = Column(Text, nullable=True)
    
    # Settlement reference
    settlement_id = Column(String(64), nullable=True, index=True)
    transaction_hash = Column(String(128), nullable=True)  # On-chain tx hash
    
    # Timestamps
    created_at = Column(DateTime(timezone=True), default=datetime.utcnow)
    confirmed_at = Column(DateTime(timezone=True), nullable=True)
    settled_at = Column(DateTime(timezone=True), nullable=True)
    
    # Indexes
    __table_args__ = (
        Index('idx_ledger_type', 'entry_type'),
        Index('idx_ledger_status', 'status'),
        Index('idx_ledger_created', 'created_at'),
        Index('idx_ledger_settlement', 'settlement_id'),
    )
    
    def __repr__(self) -> str:
        return f"<LedgerEntry(id={self.entry_id}, type={self.entry_type}, amount={self.amount_nc})>"
    
    def is_confirmed(self) -> bool:
        """Check if entry is confirmed"""
        return self.status in ["confirmed", "settled"]
    
    def is_settled(self) -> bool:
        """Check if entry is settled"""
        return self.status == "settled"


class WALEntry(Base, TimestampMixin):
    """Write-Ahead Log entry for ledger durability"""
    
    __tablename__ = "wal_entries"
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    
    # Sequence number for ordering
    sequence_number = Column(Integer, nullable=False, unique=True, index=True)
    
    # Operation details
    operation = Column(String(20), nullable=False)  # insert, update, delete
    table_name = Column(String(100), nullable=False)
    record_id = Column(String(64), nullable=False)
    
    # Data images
    before_image = Column(JSON, nullable=True)
    after_image = Column(JSON, nullable=True)
    
    # Signature for integrity
    signature = Column(Text, nullable=True)
    
    # Status
    committed = Column(String(1), default='N')
    
    # Timestamp
    created_at = Column(DateTime(timezone=True), default=datetime.utcnow)
    committed_at = Column(DateTime(timezone=True), nullable=True)
    
    # Indexes
    __table_args__ = (
        Index('idx_wal_sequence', 'sequence_number'),
        Index('idx_wal_table', 'table_name'),
        Index('idx_wal_record', 'record_id'),
        Index('idx_wal_committed', 'committed'),
    )
    
    def __repr__(self) -> str:
        return f"<WALEntry(seq={self.sequence_number}, op={self.operation}, table={self.table_name})>"
    
    def is_committed(self) -> bool:
        """Check if WAL entry is committed"""
        return self.committed == 'Y'


class LedgerSnapshot(Base, TimestampMixin):
    """Ledger snapshot for fast recovery"""
    
    __tablename__ = "ledger_snapshots"
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    snapshot_id = Column(String(64), unique=True, nullable=False, index=True)
    
    # Sequence range
    from_sequence = Column(Integer, nullable=False)
    to_sequence = Column(Integer, nullable=False)
    
    # Snapshot time
    snapshot_time = Column(DateTime(timezone=True), default=datetime.utcnow)
    
    # Account balances (stored as JSON for flexibility)
    account_balances = Column(JSON, default=dict)
    # Format: {account_id: {balance_nc, pending_nc, entry_count}}
    
    # Totals
    total_entries = Column(Integer, default=0)
    total_volume_nc = Column(Float, default=0.0)
    
    # Signature for integrity
    signature = Column(Text, nullable=True)
    
    # Indexes
    __table_args__ = (
        Index('idx_snapshot_time', 'snapshot_time'),
        Index('idx_snapshot_sequence', 'from_sequence', 'to_sequence'),
    )
    
    def __repr__(self) -> str:
        return f"<LedgerSnapshot(id={self.snapshot_id}, entries={self.total_entries})>"
    
    def get_account_balance(self, account_id: str) -> Optional[dict]:
        """Get balance for a specific account"""
        return self.account_balances.get(account_id)


class AccountBalance(Base, TimestampMixin):
    """Account balance cache for fast lookups"""
    
    __tablename__ = "account_balances"
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    account_id = Column(String(64), unique=True, nullable=False, index=True)
    
    # Balances
    available_balance_nc = Column(Float, default=0.0)
    pending_balance_nc = Column(Float, default=0.0)
    reserved_balance_nc = Column(Float, default=0.0)
    
    # Statistics
    total_debits_nc = Column(Float, default=0.0)
    total_credits_nc = Column(Float, default=0.0)
    total_entries = Column(Integer, default=0)
    
    # Last update
    last_entry_id = Column(String(64), nullable=True)
    last_entry_time = Column(DateTime(timezone=True), nullable=True)
    
    # Indexes
    __table_args__ = (
        Index('idx_balance_account', 'account_id'),
        Index('idx_balance_available', 'available_balance_nc'),
    )
    
    def __repr__(self) -> str:
        return f"<AccountBalance(account={self.account_id}, available={self.available_balance_nc})>"
    
    def get_total_balance(self) -> float:
        """Get total balance including pending"""
        return self.available_balance_nc + self.pending_balance_nc
    
    def can_spend(self, amount: float) -> bool:
        """Check if account can spend the specified amount"""
        return self.available_balance_nc >= amount
