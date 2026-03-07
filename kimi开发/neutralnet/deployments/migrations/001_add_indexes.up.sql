-- Migration: Add performance indexes
-- 添加性能优化索引

-- Additional indexes for common query patterns
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_endpoints_heartbeat ON endpoints(last_heartbeat);
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_endpoints_reputation ON endpoints(reputation_score DESC);

-- Composite indexes for session queries
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_sessions_client_state ON sessions(client_id, state);
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_sessions_created_state ON sessions(created_at, state);

-- Ledger optimization
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_ledger_client_type ON ledger_entries(client_id, entry_type);
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_ledger_created_type ON ledger_entries(created_at, entry_type);

-- Partial indexes for active records
CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_sessions_active ON sessions(client_id, state) 
WHERE state NOT IN ('CLOSED', 'FAILED');

CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_ledger_pending ON ledger_entries(client_id, status) 
WHERE status = 'pending';

CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_appeals_open ON appeal_cases(status, sla_deadline) 
WHERE status IN ('open', 'under_review');

-- Update schema version
INSERT INTO schema_migrations (version, description) 
VALUES (2, 'Add performance indexes')
ON CONFLICT (version) DO NOTHING;
