"""
NeutralNet Database Models
核心数据模型: Host, Endpoint, Session, LedgerEntry, AppealCase, AuditReceipt
"""

from sqlalchemy import (
    Column, String, Integer, Float, DateTime, Boolean, 
    Enum as SQLEnum, JSON, ForeignKey, Index, Text
)
from sqlalchemy.ext.declarative import declarative_base
from sqlalchemy.sql import func
from enum import Enum
import uuid

Base = declarative_base()

class EndpointType(str, Enum):
    RELAY = "relay"
    EXIT = "exit"
    SHA_API = "sha_api"

class EndpointTier(str, Enum):
    L0 = "L0"  # Relay-only
    L1 = "L1"  # Shared Exit
    L2 = "L2"  # Dedicated Exit + SHA

class SessionStateDB(str, Enum):
    NEW = "NEW"
    DISCOVERED = "DISCOVERED"
    HANDSHAKE_PENDING = "HANDSHAKE_PENDING"
    ESTABLISHED = "ESTABLISHED"
    RUNNING = "RUNNING"
    SETTLING = "SETTLING"
    CLOSED = "CLOSED"
    FAILED = "FAILED"

class LedgerEntryType(str, Enum):
    USAGE = "usage"
    REFUND = "refund"
    PENALTY = "penalty"
    REWARD = "reward"

class LedgerEntryStatus(str, Enum):
    PENDING = "pending"
    SETTLED = "settled"
    DISPUTED = "disputed"
    REVERSED = "reversed"

class AppealStatus(str, Enum):
    OPEN = "open"
    UNDER_REVIEW = "under_review"
    RESOLVED = "resolved"
    REJECTED = "rejected"

class Host(Base):
    """Host/节点模型"""
    __tablename__ = "hosts"

    id = Column(String(64), primary_key=True, default=lambda: str(uuid.uuid4()))
    name = Column(String(128), nullable=False)
    type = Column(SQLEnum(EndpointType), nullable=False)
    tier = Column(SQLEnum(EndpointTier), nullable=False)
    region = Column(String(32), nullable=False)
    model_family = Column(String(32), nullable=False)

    # 定价信息
    seat_fee_nc = Column(Float, default=0.0)
    per_call_nc = Column(Float, default=0.0)
    per_token_nc = Column(Float, default=0.0)

    # SLA指标
    availability = Column(Float, default=0.99)
    p95_latency_ms = Column(Integer, default=200)
    appeal_success_rate = Column(Float, default=0.95)

    # 状态
    is_active = Column(Boolean, default=True)
    is_healthy = Column(Boolean, default=True)
    reputation_score = Column(Float, default=1.0)
    stake_neut = Column(Float, default=0.0)

    # 元数据
    capabilities = Column(JSON, default=dict)
    created_at = Column(DateTime(timezone=True), server_default=func.now())
    updated_at = Column(DateTime(timezone=True), onupdate=func.now())
    last_heartbeat = Column(DateTime(timezone=True))

    __table_args__ = (
        Index("idx_hosts_region_tier", "region", "tier"),
        Index("idx_hosts_model_family", "model_family"),
        Index("idx_hosts_healthy", "is_healthy"),
    )

class Session(Base):
    """会话模型"""
    __tablename__ = "sessions"

    id = Column(String(64), primary_key=True, default=lambda: str(uuid.uuid4()))
    client_id = Column(String(64), nullable=False, index=True)

    # 需求配置
    needs_residential = Column(Boolean, default=False)
    needs_sha = Column(Boolean, default=False)
    target_region = Column(String(32))
    model_family = Column(String(32))
    latency_budget_ms = Column(Integer, default=800)

    # 预算
    budget_nc = Column(Float, nullable=False)
    quota = Column(Float, default=0.0)

    # 状态机
    state = Column(SQLEnum(SessionStateDB), default=SessionStateDB.NEW)

    # 路由信息
    primary_endpoint_id = Column(String(64), ForeignKey("hosts.id"))
    fallback_endpoint_id = Column(String(64), ForeignKey("hosts.id"))

    # 时间戳
    created_at = Column(DateTime(timezone=True), server_default=func.now())
    established_at = Column(DateTime(timezone=True))
    closed_at = Column(DateTime(timezone=True))

    # 元数据
    state_history = Column(JSON, default=list)  # 状态转移历史
    routing_metadata = Column(JSON, default=dict)

    __table_args__ = (
        Index("idx_sessions_client_state", "client_id", "state"),
        Index("idx_sessions_created", "created_at"),
    )

class LedgerEntry(Base):
    """账本条目模型"""
    __tablename__ = "ledger_entries"

    id = Column(String(64), primary_key=True, default=lambda: str(uuid.uuid4()))
    session_id = Column(String(64), ForeignKey("sessions.id"), index=True)
    client_id = Column(String(64), nullable=False, index=True)
    host_id = Column(String(64), ForeignKey("hosts.id"))

    amount_nc = Column(Float, nullable=False)
    type = Column(SQLEnum(LedgerEntryType), nullable=False)
    status = Column(SQLEnum(LedgerEntryStatus), default=LedgerEntryStatus.PENDING)

    # 分账信息
    host_share_nc = Column(Float, default=0.0)
    platform_share_nc = Column(Float, default=0.0)
    risk_pool_share_nc = Column(Float, default=0.0)

    # 元数据（列名仍为 metadata，属性名避免占用 SQLAlchemy 保留字）
    entry_metadata = Column("metadata", JSON, default=dict)
    created_at = Column(DateTime(timezone=True), server_default=func.now())
    settled_at = Column(DateTime(timezone=True))

    __table_args__ = (
        Index("idx_ledger_client_created", "client_id", "created_at"),
        Index("idx_ledger_status", "status"),
    )

class AppealCase(Base):
    """申诉工单模型"""
    __tablename__ = "appeal_cases"

    id = Column(String(64), primary_key=True, default=lambda: str(uuid.uuid4()))
    session_id = Column(String(64), ForeignKey("sessions.id"), index=True)
    client_id = Column(String(64), nullable=False)
    host_id = Column(String(64), ForeignKey("hosts.id"))

    # 申诉内容
    reason = Column(Text, nullable=False)
    evidence = Column(JSON, default=dict)

    # 状态
    status = Column(SQLEnum(AppealStatus), default=AppealStatus.OPEN)

    # SLA计时
    opened_at = Column(DateTime(timezone=True), server_default=func.now())
    sla_deadline = Column(DateTime(timezone=True))
    resolved_at = Column(DateTime(timezone=True))

    # 结果
    resolution = Column(Text)
    penalty_applied_nc = Column(Float, default=0.0)

    __table_args__ = (
        Index("idx_appeals_status", "status"),
        Index("idx_appeals_sla", "sla_deadline"),
    )

class AuditReceipt(Base):
    """审计回执模型"""
    __tablename__ = "audit_receipts"

    id = Column(String(64), primary_key=True, default=lambda: str(uuid.uuid4()))
    session_id = Column(String(64), ForeignKey("sessions.id"), unique=True, index=True)

    # 执行证据
    rule_hash = Column(String(128), nullable=False)
    config_version = Column(String(32), nullable=False)
    config_signature = Column(String(256))

    # 用量信息
    usage_nc = Column(Float, nullable=False)
    route_summary = Column(JSON, nullable=False)

    # 签名
    signed = Column(Boolean, default=False)
    signature = Column(String(256))

    created_at = Column(DateTime(timezone=True), server_default=func.now())

    __table_args__ = (
        Index("idx_receipts_rule", "rule_hash"),
    )
