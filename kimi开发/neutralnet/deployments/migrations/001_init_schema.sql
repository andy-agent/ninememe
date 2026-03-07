-- NeutralNet Database Schema Initialization
-- Phase 2: Session & Routing Core
-- PostgreSQL 14+

-- Enable required extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ============================================
-- Core Tables
-- ============================================

-- Hosts/Nodes Table
CREATE TABLE IF NOT EXISTS hosts (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name VARCHAR(128) NOT NULL,
    type VARCHAR(32) NOT NULL CHECK (type IN ('relay', 'exit', 'sha_api')),
    tier VARCHAR(8) NOT NULL CHECK (tier IN ('L0', 'L1', 'L2')),
    region VARCHAR(32) NOT NULL,
    model_family VARCHAR(32) NOT NULL,
    
    -- Pricing
    seat_fee_nc DECIMAL(18, 8) DEFAULT 0.0,
    per_call_nc DECIMAL(18, 8) DEFAULT 0.0,
    per_token_nc DECIMAL(18, 10) DEFAULT 0.0,
    
    -- SLA Metrics
    availability DECIMAL(5, 4) DEFAULT 0.99,
    p95_latency_ms INTEGER DEFAULT 200,
    appeal_success_rate DECIMAL(5, 4) DEFAULT 0.95,
    
    -- Status
    is_active BOOLEAN DEFAULT TRUE,
    is_healthy BOOLEAN DEFAULT TRUE,
    reputation_score DECIMAL(5, 4) DEFAULT 1.0,
    stake_neut DECIMAL(18, 8) DEFAULT 0.0,
    
    -- Metadata
    capabilities JSONB DEFAULT '{}',
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    last_heartbeat TIMESTAMPTZ,
    
    -- Constraints
    CONSTRAINT chk_availability CHECK (availability >= 0 AND availability <= 1),
    CONSTRAINT chk_reputation CHECK (reputation_score >= 0 AND reputation_score <= 1),
    CONSTRAINT chk_p95_latency CHECK (p95_latency_ms >= 0)
);

-- Sessions Table
CREATE TABLE IF NOT EXISTS sessions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    client_id UUID NOT NULL,
    
    -- Request Configuration
    needs_residential BOOLEAN DEFAULT FALSE,
    needs_sha BOOLEAN DEFAULT FALSE,
    target_region VARCHAR(32),
    model_family VARCHAR(32),
    latency_budget_ms INTEGER DEFAULT 800,
    
    -- Budget
    budget_nc DECIMAL(18, 8) NOT NULL,
    quota DECIMAL(18, 8) DEFAULT 0.0,
    used_nc DECIMAL(18, 8) DEFAULT 0.0,
    
    -- State Machine
    state VARCHAR(32) NOT NULL DEFAULT 'NEW' CHECK (
        state IN ('NEW', 'DISCOVERED', 'HANDSHAKE_PENDING', 'ESTABLISHED', 
                  'RUNNING', 'PAUSED', 'SUSPENDED', 'SETTLING', 'CLOSED', 'FAILED')
    ),
    
    -- Routing
    primary_endpoint_id UUID REFERENCES hosts(id) ON DELETE SET NULL,
    fallback_endpoint_id UUID REFERENCES hosts(id) ON DELETE SET NULL,
    current_endpoint_id UUID REFERENCES hosts(id) ON DELETE SET NULL,
    failover_count INTEGER DEFAULT 0,
    
    -- Timestamps
    created_at TIMESTAMPTZ DEFAULT NOW(),
    discovered_at TIMESTAMPTZ,
    established_at TIMESTAMPTZ,
    closed_at TIMESTAMPTZ,
    last_activity_at TIMESTAMPTZ DEFAULT NOW(),
    
    -- Metadata
    state_history JSONB DEFAULT '[]',
    routing_metadata JSONB DEFAULT '{}',
    handshake_metadata JSONB DEFAULT '{}',
    
    -- Constraints
    CONSTRAINT chk_budget CHECK (budget_nc > 0),
    CONSTRAINT chk_quota CHECK (quota >= 0),
    CONSTRAINT chk_used_nc CHECK (used_nc >= 0)
);

-- Ledger Entries Table
CREATE TABLE IF NOT EXISTS ledger_entries (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    session_id UUID NOT NULL REFERENCES sessions(id) ON DELETE CASCADE,
    client_id UUID NOT NULL,
    host_id UUID REFERENCES hosts(id) ON DELETE SET NULL,
    
    -- Transaction Details
    amount_nc DECIMAL(18, 8) NOT NULL,
    type VARCHAR(32) NOT NULL CHECK (type IN ('usage', 'refund', 'penalty', 'reward', 'deposit')),
    status VARCHAR(32) NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'settled', 'disputed', 'reversed')),
    
    -- Revenue Split
    host_share_nc DECIMAL(18, 8) DEFAULT 0.0,
    platform_share_nc DECIMAL(18, 8) DEFAULT 0.0,
    risk_pool_share_nc DECIMAL(18, 8) DEFAULT 0.0,
    
    -- Metadata
    description TEXT,
    metadata JSONB DEFAULT '{}',
    created_at TIMESTAMPTZ DEFAULT NOW(),
    settled_at TIMESTAMPTZ,
    
    -- Constraints
    CONSTRAINT chk_amount CHECK (amount_nc >= 0),
    CONSTRAINT chk_shares CHECK (host_share_nc + platform_share_nc + risk_pool_share_nc <= amount_nc)
);

-- Appeal Cases Table
CREATE TABLE IF NOT EXISTS appeal_cases (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    session_id UUID NOT NULL REFERENCES sessions(id) ON DELETE CASCADE,
    client_id UUID NOT NULL,
    host_id UUID REFERENCES hosts(id) ON DELETE SET NULL,
    
    -- Appeal Content
    reason VARCHAR(64) NOT NULL,
    description TEXT NOT NULL,
    evidence JSONB DEFAULT '{}',
    
    -- Status
    status VARCHAR(32) NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'under_review', 'resolved', 'rejected')),
    resolution TEXT,
    
    -- SLA Timing
    opened_at TIMESTAMPTZ DEFAULT NOW(),
    sla_deadline TIMESTAMPTZ NOT NULL,
    resolved_at TIMESTAMPTZ,
    
    -- Penalty
    penalty_applied_nc DECIMAL(18, 8) DEFAULT 0.0,
    
    -- Assignee
    assigned_to UUID,
    
    -- Constraints
    CONSTRAINT chk_sla_deadline CHECK (sla_deadline > opened_at)
);

-- Audit Receipts Table
CREATE TABLE IF NOT EXISTS audit_receipts (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    session_id UUID NOT NULL UNIQUE REFERENCES sessions(id) ON DELETE CASCADE,
    
    -- Execution Evidence
    rule_hash VARCHAR(128) NOT NULL,
    config_version VARCHAR(32) NOT NULL,
    config_signature VARCHAR(256),
    
    -- Usage Information
    usage_nc DECIMAL(18, 8) NOT NULL,
    route_summary JSONB NOT NULL,
    
    -- Signatures
    signed BOOLEAN DEFAULT FALSE,
    signature VARCHAR(256),
    signed_at TIMESTAMPTZ,
    
    created_at TIMESTAMPTZ DEFAULT NOW(),
    
    -- Constraints
    CONSTRAINT chk_usage CHECK (usage_nc >= 0)
);

-- State Events Table (for replay)
CREATE TABLE IF NOT EXISTS state_events (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    session_id UUID NOT NULL REFERENCES sessions(id) ON DELETE CASCADE,
    event_id VARCHAR(64) NOT NULL,
    
    -- Event Details
    from_state VARCHAR(32) NOT NULL,
    to_state VARCHAR(32) NOT NULL,
    transition_type VARCHAR(32) NOT NULL CHECK (transition_type IN ('normal', 'failure', 'recovery', 'admin', 'timeout')),
    triggered_by VARCHAR(128) NOT NULL,
    
    -- Metadata
    metadata JSONB DEFAULT '{}',
    validation_result BOOLEAN DEFAULT TRUE,
    error_message TEXT,
    
    created_at TIMESTAMPTZ DEFAULT NOW(),
    
    -- Constraints
    UNIQUE(session_id, event_id)
);

-- Failover Events Table
CREATE TABLE IF NOT EXISTS failover_events (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    session_id UUID NOT NULL REFERENCES sessions(id) ON DELETE CASCADE,
    
    -- Failover Details
    from_host_id UUID REFERENCES hosts(id) ON DELETE SET NULL,
    to_host_id UUID REFERENCES hosts(id) ON DELETE SET NULL,
    reason VARCHAR(64) NOT NULL,
    
    -- Performance
    latency_ms DECIMAL(10, 2),
    success BOOLEAN NOT NULL,
    
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Handshake Challenges Table
CREATE TABLE IF NOT EXISTS handshake_challenges (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    session_id UUID NOT NULL REFERENCES sessions(id) ON DELETE CASCADE,
    challenge_id VARCHAR(64) NOT NULL UNIQUE,
    
    -- Challenge Details
    challenge_type VARCHAR(32) NOT NULL CHECK (challenge_type IN ('pow', 'stake', 'rate_limit')),
    difficulty INTEGER,
    nonce VARCHAR(64),
    target_prefix VARCHAR(16),
    
    -- Status
    status VARCHAR(32) NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'responded', 'verified', 'expired', 'failed')),
    
    -- Timestamps
    created_at TIMESTAMPTZ DEFAULT NOW(),
    expires_at TIMESTAMPTZ NOT NULL,
    responded_at TIMESTAMPTZ,
    verified_at TIMESTAMPTZ,
    
    -- Response
    response_data JSONB,
    retry_count INTEGER DEFAULT 0,
    
    -- Constraints
    CONSTRAINT chk_expires CHECK (expires_at > created_at)
);

-- Circuit Breaker Events Table
CREATE TABLE IF NOT EXISTS circuit_breaker_events (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    circuit_name VARCHAR(64) NOT NULL,
    
    -- Event Details
    event_type VARCHAR(32) NOT NULL CHECK (event_type IN ('state_change', 'request_allowed', 'request_denied')),
    from_state VARCHAR(32),
    to_state VARCHAR(32),
    
    -- Metrics
    error_rate DECIMAL(5, 4),
    latency_ms DECIMAL(10, 2),
    
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================
-- Views
-- ============================================

-- Active Sessions View
CREATE OR REPLACE VIEW active_sessions AS
SELECT 
    s.*,
    h.name as primary_host_name,
    h.region as primary_host_region,
    EXTRACT(EPOCH FROM (NOW() - s.created_at)) as duration_seconds
FROM sessions s
LEFT JOIN hosts h ON s.primary_endpoint_id = h.id
WHERE s.state IN ('ESTABLISHED', 'RUNNING', 'PAUSED')
AND s.is_active = TRUE;

-- Session Health View
CREATE OR REPLACE VIEW session_health AS
SELECT 
    s.id,
    s.state,
    s.client_id,
    s.budget_nc,
    s.quota,
    s.used_nc,
    s.failover_count,
    CASE 
        WHEN s.state IN ('CLOSED', 'FAILED') THEN 'terminal'
        WHEN s.state IN ('ESTABLISHED', 'RUNNING') THEN 'healthy'
        WHEN s.state IN ('SETTLING') THEN 'closing'
        ELSE 'pending'
    END as health_status,
    EXTRACT(EPOCH FROM (NOW() - s.last_activity_at)) as idle_seconds
FROM sessions s;

-- Host Performance View
CREATE OR REPLACE VIEW host_performance AS
SELECT 
    h.id,
    h.name,
    h.region,
    h.tier,
    h.is_healthy,
    h.reputation_score,
    h.availability,
    h.p95_latency_ms,
    COUNT(DISTINCT s.id) as active_sessions,
    COUNT(DISTINCT fe.id) as failover_count_24h
FROM hosts h
LEFT JOIN sessions s ON h.id = s.current_endpoint_id AND s.state IN ('ESTABLISHED', 'RUNNING')
LEFT JOIN failover_events fe ON h.id = fe.from_host_id AND fe.created_at > NOW() - INTERVAL '24 hours'
GROUP BY h.id, h.name, h.region, h.tier, h.is_healthy, h.reputation_score, h.availability, h.p95_latency_ms;

-- ============================================
-- Functions
-- ============================================

-- Update timestamp trigger function
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Update session last_activity trigger function
CREATE OR REPLACE FUNCTION update_session_last_activity()
RETURNS TRIGGER AS $$
BEGIN
    NEW.last_activity_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Calculate revenue split function
CREATE OR REPLACE FUNCTION calculate_revenue_split(
    amount DECIMAL(18, 8),
    host_share_ratio DECIMAL(5, 4) DEFAULT 0.70,
    platform_share_ratio DECIMAL(5, 4) DEFAULT 0.20,
    risk_pool_ratio DECIMAL(5, 4) DEFAULT 0.10
)
RETURNS TABLE(host_share DECIMAL(18, 8), platform_share DECIMAL(18, 8), risk_pool_share DECIMAL(18, 8)) AS $$
BEGIN
    RETURN QUERY SELECT 
        ROUND(amount * host_share_ratio, 8),
        ROUND(amount * platform_share_ratio, 8),
        ROUND(amount * risk_pool_ratio, 8);
END;
$$ LANGUAGE plpgsql;

-- ============================================
-- Triggers
-- ============================================

-- Hosts updated_at trigger
CREATE TRIGGER update_hosts_updated_at
    BEFORE UPDATE ON hosts
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- Sessions last_activity trigger
CREATE TRIGGER update_sessions_last_activity
    BEFORE UPDATE ON sessions
    FOR EACH ROW
    EXECUTE FUNCTION update_session_last_activity();

-- ============================================
-- Comments
-- ============================================

COMMENT ON TABLE hosts IS 'Registered compute nodes in the NeutralNet network';
COMMENT ON TABLE sessions IS 'Client sessions with state machine tracking';
COMMENT ON TABLE ledger_entries IS 'Financial transactions and revenue splits';
COMMENT ON TABLE appeal_cases IS 'Dispute resolution cases';
COMMENT ON TABLE audit_receipts IS 'Cryptographic audit receipts for session execution';
COMMENT ON TABLE state_events IS 'State machine transition events for replay';
COMMENT ON TABLE failover_events IS 'Route failover events for analysis';
COMMENT ON TABLE handshake_challenges IS 'Economic handshake challenge records';
COMMENT ON TABLE circuit_breaker_events IS 'Circuit breaker state changes';
