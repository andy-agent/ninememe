-- NeutralNet Database Schema Initialization
-- 数据库初始化脚本 - 创建核心表结构

-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- Schema version tracking
CREATE TABLE IF NOT EXISTS schema_migrations (
    version INTEGER PRIMARY KEY,
    applied_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    description TEXT
);

-- Nodes/Endpoints Registry
CREATE TABLE IF NOT EXISTS endpoints (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    node_id VARCHAR(64) UNIQUE NOT NULL,
    node_type VARCHAR(20) NOT NULL CHECK (node_type IN ('relay', 'exit', 'sha_api')),
    tier VARCHAR(10) NOT NULL CHECK (tier IN ('L0', 'L1', 'L2')),
    region VARCHAR(32) NOT NULL,
    host_address VARCHAR(255) NOT NULL,
    api_port INTEGER DEFAULT 8080,
    grpc_port INTEGER DEFAULT 50051,
    model_families TEXT[],
    pricing JSONB DEFAULT '{}',
    sla JSONB DEFAULT '{}',
    reputation_score DECIMAL(5,2) DEFAULT 50.00,
    stake_amount DECIMAL(20,8) DEFAULT 0,
    status VARCHAR(20) DEFAULT 'pending' CHECK (status IN ('pending', 'active', 'degraded', 'down', 'banned')),
    last_heartbeat TIMESTAMP WITH TIME ZONE,
    metadata JSONB DEFAULT '{}',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_endpoints_type ON endpoints(node_type);
CREATE INDEX idx_endpoints_region ON endpoints(region);
CREATE INDEX idx_endpoints_status ON endpoints(status);
CREATE INDEX idx_endpoints_tier ON endpoints(tier);
CREATE INDEX idx_endpoints_model_families ON endpoints USING GIN(model_families);

-- Sessions
CREATE TABLE IF NOT EXISTS sessions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    session_id VARCHAR(64) UNIQUE NOT NULL,
    client_id VARCHAR(64) NOT NULL,
    tier VARCHAR(10) NOT NULL CHECK (tier IN ('L0', 'L1', 'L2')),
    needs_residential BOOLEAN DEFAULT FALSE,
    needs_sha BOOLEAN DEFAULT FALSE,
    target_region VARCHAR(32),
    model_family VARCHAR(32),
    latency_budget_ms INTEGER DEFAULT 1000,
    budget_nc DECIMAL(20,8) NOT NULL,
    quota DECIMAL(20,8),
    state VARCHAR(32) DEFAULT 'NEW' CHECK (state IN ('NEW', 'DISCOVERED', 'HANDSHAKE_PENDING', 'ESTABLISHED', 'RUNNING', 'SETTLING', 'CLOSED', 'FAILED')),
    primary_endpoint_id UUID REFERENCES endpoints(id),
    fallback_endpoint_id UUID REFERENCES endpoints(id),
    handshake_signature VARCHAR(255),
    prepay_nc DECIMAL(20,8) DEFAULT 0,
    usage_nc DECIMAL(20,8) DEFAULT 0,
    route_summary JSONB DEFAULT '{}',
    metadata JSONB DEFAULT '{}',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    closed_at TIMESTAMP WITH TIME ZONE
);

CREATE INDEX idx_sessions_client ON sessions(client_id);
CREATE INDEX idx_sessions_state ON sessions(state);
CREATE INDEX idx_sessions_created ON sessions(created_at);
CREATE INDEX idx_sessions_endpoint ON sessions(primary_endpoint_id);

-- Ledger Entries
CREATE TABLE IF NOT EXISTS ledger_entries (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    entry_id VARCHAR(64) UNIQUE NOT NULL,
    session_id VARCHAR(64) REFERENCES sessions(session_id),
    client_id VARCHAR(64) NOT NULL,
    endpoint_id UUID REFERENCES endpoints(id),
    amount_nc DECIMAL(20,8) NOT NULL,
    entry_type VARCHAR(20) NOT NULL CHECK (entry_type IN ('usage', 'refund', 'penalty', 'reward', 'settlement')),
    status VARCHAR(20) DEFAULT 'pending' CHECK (status IN ('pending', 'settled', 'disputed', 'reversed')),
    tx_hash VARCHAR(128),
    metadata JSONB DEFAULT '{}',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    settled_at TIMESTAMP WITH TIME ZONE
);

CREATE INDEX idx_ledger_client ON ledger_entries(client_id);
CREATE INDEX idx_ledger_session ON ledger_entries(session_id);
CREATE INDEX idx_ledger_type ON ledger_entries(entry_type);
CREATE INDEX idx_ledger_status ON ledger_entries(status);
CREATE INDEX idx_ledger_created ON ledger_entries(created_at);

-- Settlement Batches
CREATE TABLE IF NOT EXISTS settlement_batches (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    batch_id VARCHAR(64) UNIQUE NOT NULL,
    period_start TIMESTAMP WITH TIME ZONE NOT NULL,
    period_end TIMESTAMP WITH TIME ZONE NOT NULL,
    total_amount_nc DECIMAL(20,8) NOT NULL DEFAULT 0,
    host_share DECIMAL(5,4) DEFAULT 0.7000,
    platform_share DECIMAL(5,4) DEFAULT 0.2500,
    risk_pool_share DECIMAL(5,4) DEFAULT 0.0500,
    status VARCHAR(20) DEFAULT 'pending' CHECK (status IN ('pending', 'processing', 'completed', 'failed')),
    tx_hash VARCHAR(128),
    metadata JSONB DEFAULT '{}',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    completed_at TIMESTAMP WITH TIME ZONE
);

CREATE INDEX idx_settlement_period ON settlement_batches(period_start, period_end);
CREATE INDEX idx_settlement_status ON settlement_batches(status);

-- Risk Pool
CREATE TABLE IF NOT EXISTS risk_pool (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    balance_nc DECIMAL(20,8) DEFAULT 0,
    total_funded_nc DECIMAL(20,8) DEFAULT 0,
    total_paid_out_nc DECIMAL(20,8) DEFAULT 0,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Risk Pool Transactions
CREATE TABLE IF NOT EXISTS risk_pool_transactions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    tx_type VARCHAR(20) NOT NULL CHECK (tx_type IN ('funding', 'payout', 'reserve')),
    amount_nc DECIMAL(20,8) NOT NULL,
    claim_id UUID,
    description TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Claims/Appeals
CREATE TABLE IF NOT EXISTS appeal_cases (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    case_id VARCHAR(64) UNIQUE NOT NULL,
    session_id VARCHAR(64) REFERENCES sessions(session_id),
    client_id VARCHAR(64) NOT NULL,
    endpoint_id UUID REFERENCES endpoints(id),
    appeal_type VARCHAR(32) NOT NULL,
    description TEXT,
    evidence JSONB DEFAULT '{}',
    status VARCHAR(20) DEFAULT 'open' CHECK (status IN ('open', 'under_review', 'resolved', 'rejected', 'escalated')),
    sla_deadline TIMESTAMP WITH TIME ZONE,
    resolution TEXT,
    compensation_nc DECIMAL(20,8) DEFAULT 0,
    assigned_to VARCHAR(64),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    resolved_at TIMESTAMP WITH TIME ZONE
);

CREATE INDEX idx_appeals_client ON appeal_cases(client_id);
CREATE INDEX idx_appeals_status ON appeal_cases(status);
CREATE INDEX idx_appeals_sla ON appeal_cases(sla_deadline);
CREATE INDEX idx_appeals_endpoint ON appeal_cases(endpoint_id);

-- SLA Records
CREATE TABLE IF NOT EXISTS sla_records (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    endpoint_id UUID REFERENCES endpoints(id),
    period_start DATE NOT NULL,
    period_end DATE NOT NULL,
    availability_percent DECIMAL(5,2),
    p95_latency_ms INTEGER,
    appeal_success_rate DECIMAL(5,2),
    recovery_time_seconds INTEGER,
    dispute_rate DECIMAL(5,4),
    violations INTEGER DEFAULT 0,
    penalties_applied JSONB DEFAULT '{}',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_sla_endpoint ON sla_records(endpoint_id);
CREATE INDEX idx_sla_period ON sla_records(period_start, period_end);

-- Audit Receipts
CREATE TABLE IF NOT EXISTS audit_receipts (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    receipt_id VARCHAR(64) UNIQUE NOT NULL,
    session_id VARCHAR(64) REFERENCES sessions(session_id),
    rule_version VARCHAR(64) NOT NULL,
    rule_hash VARCHAR(128) NOT NULL,
    config_signature VARCHAR(255),
    usage_nc DECIMAL(20,8),
    route_summary JSONB,
    receipt_signature VARCHAR(255),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_receipts_session ON audit_receipts(session_id);
CREATE INDEX idx_receipts_rule ON audit_receipts(rule_version);

-- Circuit Breaker Events
CREATE TABLE IF NOT EXISTS circuit_breaker_events (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    event_id VARCHAR(64) UNIQUE NOT NULL,
    endpoint_id UUID REFERENCES endpoints(id),
    level INTEGER NOT NULL CHECK (level IN (1, 2, 3)),
    trigger_reason TEXT NOT NULL,
    metrics_snapshot JSONB,
    action_taken VARCHAR(64),
    auto_recovered BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    recovered_at TIMESTAMP WITH TIME ZONE
);

CREATE INDEX idx_cb_endpoint ON circuit_breaker_events(endpoint_id);
CREATE INDEX idx_cb_level ON circuit_breaker_events(level);
CREATE INDEX idx_cb_created ON circuit_breaker_events(created_at);

-- Policy Configuration
CREATE TABLE IF NOT EXISTS policy_config (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    config_key VARCHAR(128) UNIQUE NOT NULL,
    config_value JSONB NOT NULL,
    version INTEGER DEFAULT 1,
    rule_hash VARCHAR(128),
    signature VARCHAR(255),
    effective_from TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    effective_until TIMESTAMP WITH TIME ZONE,
    created_by VARCHAR(64),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_policy_key ON policy_config(config_key);
CREATE INDEX idx_policy_effective ON policy_config(effective_from, effective_until);

-- Insert initial risk pool record
INSERT INTO risk_pool (id, balance_nc) VALUES (uuid_generate_v4(), 0)
ON CONFLICT DO NOTHING;

-- Insert schema version
INSERT INTO schema_migrations (version, description) 
VALUES (1, 'Initial schema creation')
ON CONFLICT (version) DO NOTHING;
