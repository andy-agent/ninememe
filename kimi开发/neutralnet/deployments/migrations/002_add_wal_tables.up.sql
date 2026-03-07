-- Migration: Add WAL and snapshot tables for ledger
-- 添加账本WAL和快照表

-- WAL (Write-Ahead Log) table
CREATE TABLE IF NOT EXISTS ledger_wal (
    id BIGSERIAL PRIMARY KEY,
    wal_id VARCHAR(64) UNIQUE NOT NULL,
    sequence_number BIGINT NOT NULL,
    entry_type VARCHAR(32) NOT NULL,
    payload JSONB NOT NULL,
    checksum VARCHAR(128) NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_wal_sequence ON ledger_wal(sequence_number);
CREATE INDEX idx_wal_created ON ledger_wal(created_at);

-- Snapshots table
CREATE TABLE IF NOT EXISTS ledger_snapshots (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    snapshot_id VARCHAR(64) UNIQUE NOT NULL,
    sequence_number BIGINT NOT NULL,
    snapshot_data JSONB NOT NULL,
    checksum VARCHAR(128) NOT NULL,
    file_path VARCHAR(512),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_snapshots_sequence ON ledger_snapshots(sequence_number);
CREATE INDEX idx_snapshots_created ON ledger_snapshots(created_at);

-- WAL replay tracking
CREATE TABLE IF NOT EXISTS wal_replay_status (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    last_sequence BIGINT DEFAULT 0,
    last_snapshot_sequence BIGINT DEFAULT 0,
    replay_count INTEGER DEFAULT 0,
    last_replay_at TIMESTAMP WITH TIME ZONE,
    status VARCHAR(20) DEFAULT 'idle' CHECK (status IN ('idle', 'replaying', 'failed')),
    error_message TEXT,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Insert initial replay status
INSERT INTO wal_replay_status (id, last_sequence, last_snapshot_sequence)
VALUES (uuid_generate_v4(), 0, 0)
ON CONFLICT DO NOTHING;

-- Update schema version
INSERT INTO schema_migrations (version, description) 
VALUES (3, 'Add WAL and snapshot tables')
ON CONFLICT (version) DO NOTHING;
