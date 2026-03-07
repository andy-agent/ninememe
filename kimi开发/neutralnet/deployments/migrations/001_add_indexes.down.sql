-- Migration: Rollback performance indexes
-- 回滚性能优化索引

DROP INDEX IF EXISTS idx_endpoints_heartbeat;
DROP INDEX IF EXISTS idx_endpoints_reputation;
DROP INDEX IF EXISTS idx_sessions_client_state;
DROP INDEX IF EXISTS idx_sessions_created_state;
DROP INDEX IF EXISTS idx_ledger_client_type;
DROP INDEX IF EXISTS idx_ledger_created_type;
DROP INDEX IF EXISTS idx_sessions_active;
DROP INDEX IF EXISTS idx_ledger_pending;
DROP INDEX IF EXISTS idx_appeals_open;

DELETE FROM schema_migrations WHERE version = 2;
