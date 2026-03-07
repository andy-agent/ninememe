"""
Base SQLAlchemy models and mixins
"""

import uuid
from datetime import datetime
from typing import Any

from sqlalchemy import Column, DateTime, String, create_engine, event
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.ext.declarative import declarative_base
from sqlalchemy.orm import declared_attr, sessionmaker

# Create base class for all models
Base = declarative_base()


class TimestampMixin:
    """Mixin to add created_at and updated_at timestamps"""
    
    created_at = Column(DateTime(timezone=True), default=datetime.utcnow, nullable=False)
    updated_at = Column(DateTime(timezone=True), default=datetime.utcnow, onupdate=datetime.utcnow, nullable=False)


class UUIDMixin:
    """Mixin to add UUID primary key"""
    
    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)


class SoftDeleteMixin:
    """Mixin to add soft delete support"""
    
    deleted_at = Column(DateTime(timezone=True), nullable=True)
    is_deleted = Column(String(1), default='N', nullable=False)
    
    @declared_attr
    def __mapper_args__(cls) -> dict[str, Any]:
        return {
            "exclude_properties": ["deleted_at", "is_deleted"]
        }


def generate_uuid() -> uuid.UUID:
    """Generate a new UUID"""
    return uuid.uuid4()


# Database connection utilities

class DatabaseManager:
    """Manager for database connections and sessions"""
    
    def __init__(self, database_url: str):
        self.engine = create_engine(
            database_url,
            pool_size=20,
            max_overflow=30,
            pool_pre_ping=True,
            pool_recycle=3600,
        )
        self.SessionLocal = sessionmaker(
            autocommit=False,
            autoflush=False,
            bind=self.engine
        )
    
    def create_tables(self) -> None:
        """Create all tables"""
        Base.metadata.create_all(bind=self.engine)
    
    def drop_tables(self) -> None:
        """Drop all tables"""
        Base.metadata.drop_all(bind=self.engine)
    
    def get_session(self):
        """Get a new database session"""
        return self.SessionLocal()
    
    def close(self) -> None:
        """Close database connections"""
        self.engine.dispose()


# Event listeners for automatic timestamp updates

@event.listens_for(Base, 'before_insert', propagate=True)
def set_created_at(mapper, connection, target):
    """Set created_at timestamp before insert"""
    if hasattr(target, 'created_at') and target.created_at is None:
        target.created_at = datetime.utcnow()
    if hasattr(target, 'updated_at') and target.updated_at is None:
        target.updated_at = datetime.utcnow()


@event.listens_for(Base, 'before_update', propagate=True)
def set_updated_at(mapper, connection, target):
    """Set updated_at timestamp before update"""
    if hasattr(target, 'updated_at'):
        target.updated_at = datetime.utcnow()
