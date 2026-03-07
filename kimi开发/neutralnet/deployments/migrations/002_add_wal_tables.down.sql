-- Migration: Rollback WAL tables
-- 回滚WAL表

DROP TABLE IF EXISTS ledger_wal CASCADE;
DROP TABLE IF EXISTS ledger_snapshots CASCADE;
DROP TABLE IF EXISTS wal_replay_status CASCADE;

DELETE FROM schema_migrations WHERE version = 3;
