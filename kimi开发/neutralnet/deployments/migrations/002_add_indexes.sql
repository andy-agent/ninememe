-- NeutralNet Database Indexes
-- Phase 2: Performance Optimization
-- PostgreSQL 14+

-- ============================================
-- Hosts Table Indexes
-- ============================================

-- Primary lookup indexes
CREATE INDEX IF NOT EXISTS idx_hosts_region_tier 
    ON hosts(region, tier) 
    WHERE is_active = TRUE;

CREATE INDEX IF NOT EXISTS idx_hosts_model_family 
    ON hosts(model_family) 
    WHERE is_active = TRUE;

CREATE INDEX IF NOT EXISTS idx_hosts_healthy 
    ON hosts(is_healthy, is_active) 
    WHERE is_active = TRUE;

-- Performance indexes
CREATE INDEX IF NOT EXISTS idx_hosts_reputation 
    ON hosts(reputation_score DESC) 
    WHERE is_healthy = TRUE AND is_active = TRUE;

CREATE INDEX IF NOT EXISTS idx_hosts_latency 
    ON hosts(p95_latency_ms ASC) 
    WHERE is_healthy = TRUE AND is_active = TRUE;

-- Composite index for routing queries
CREATE INDEX IF NOT EXISTS idx_hosts_routing 
    ON hosts(region, tier, model_family, is_healthy, is_active);

-- Last heartbeat index for health checks
CREATE INDEX IF NOT EXISTS idx_hosts_heartbeat 
    ON hosts(last_heartbeat DESC) 
    WHERE is_active = TRUE;

-- ============================================
-- Sessions Table Indexes
-- ============================================

-- Primary lookup indexes
CREATE INDEX IF NOT EXISTS idx_sessions_client_state 
    ON sessions(client_id, state);

CREATE INDEX IF NOT EXISTS idx_sessions_created 
    ON sessions(created_at DESC);

-- State-based indexes
CREATE INDEX IF NOT EXISTS idx_sessions_state 
    ON sessions(state) 
    WHERE state IN ('ESTABLISHED', 'RUNNING', 'PAUSED');

CREATE INDEX IF NOT EXISTS idx_sessions_active 
    ON sessions(client_id, state) 
    WHERE state IN ('ESTABLISHED', 'RUNNING', 'PAUSED');

-- Endpoint indexes for routing
CREATE INDEX IF NOT EXISTS idx_sessions_primary_endpoint 
    ON sessions(primary_endpoint_id) 
    WHERE state IN ('ESTABLISHED', 'RUNNING');

CREATE INDEX IF NOT EXISTS idx_sessions_current_endpoint 
    ON sessions(current_endpoint_id) 
    WHERE state IN ('ESTABLISHED', 'RUNNING');

-- Activity tracking
CREATE INDEX IF NOT EXISTS idx_sessions_last_activity 
    ON sessions(last_activity_at DESC);

-- Composite index for session queries
CREATE INDEX IF NOT EXISTS idx_sessions_query 
    ON sessions(client_id, state, created_at DESC);

-- GIN index for JSONB metadata
CREATE INDEX IF NOT EXISTS idx_sessions_metadata 
    ON sessions USING GIN(routing_metadata);

CREATE INDEX IF NOT EXISTS idx_sessions_state_history 
    ON sessions USING GIN(state_history);

-- ============================================
-- Ledger Entries Table Indexes
-- ============================================

-- Primary lookup indexes
CREATE INDEX IF NOT EXISTS idx_ledger_client_created 
    ON ledger_entries(client_id, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_ledger_status 
    ON entries(status);

-- Session-based lookup
CREATE INDEX IF NOT EXISTS idx_ledger_session 
    ON ledger_entries(session_id, created_at DESC);

-- Settlement queries
CREATE INDEX IF NOT EXISTS idx_ledger_settlement 
    ON ledger_entries(status, created_at) 
    WHERE status = 'pending';

-- Host revenue queries
CREATE INDEX IF NOT EXISTS idx_ledger_host 
    ON ledger_entries(host_id, created_at DESC) 
    WHERE status = 'settled';

-- GIN index for metadata
CREATE INDEX IF NOT EXISTS idx_ledger_metadata 
    ON ledger_entries USING GIN(metadata);

-- ============================================
-- Appeal Cases Table Indexes
-- ============================================

-- Status-based indexes
CREATE INDEX IF NOT EXISTS idx_appeals_status 
    ON appeal_cases(status);

CREATE INDEX IF NOT EXISTS idx_appeals_open 
    ON appeal_cases(status, opened_at) 
    WHERE status IN ('open', 'under_review');

-- SLA tracking
CREATE INDEX IF NOT EXISTS idx_appeals_sla 
    ON appeal_cases(sla_deadline) 
    WHERE status IN ('open', 'under_review');

-- Client lookup
CREATE INDEX IF NOT EXISTS idx_appeals_client 
    ON appeal_cases(client_id, opened_at DESC);

-- Host lookup
CREATE INDEX IF NOT EXISTS idx_appeals_host 
    ON appeal_cases(host_id, opened_at DESC);

-- Session lookup
CREATE INDEX IF NOT EXISTS idx_appeals_session 
    ON appeal_cases(session_id);

-- GIN index for evidence
CREATE INDEX IF NOT EXISTS idx_appeals_evidence 
    ON appeal_cases USING GIN(evidence);

-- ============================================
-- Audit Receipts Table Indexes
-- ============================================

-- Rule hash index for verification
CREATE INDEX IF NOT EXISTS idx_receipts_rule 
    ON audit_receipts(rule_hash);

-- Session lookup (unique constraint already creates index)
-- CREATE UNIQUE INDEX idx_receipts_session ON audit_receipts(session_id);

-- Unsigned receipts for batch processing
CREATE INDEX IF NOT EXISTS idx_receipts_unsigned 
    ON audit_receipts(signed) 
    WHERE signed = FALSE;

-- ============================================
-- State Events Table Indexes
-- ============================================

-- Session-based lookup
CREATE INDEX IF NOT EXISTS idx_state_events_session 
    ON state_events(session_id, created_at DESC);

-- Event ID lookup
CREATE INDEX IF NOT EXISTS idx_state_events_event_id 
    ON state_events(session_id, event_id);

-- Replay queries
CREATE INDEX IF NOT EXISTS idx_state_events_replay 
    ON state_events(session_id, created_at ASC);

-- Transition type analysis
CREATE INDEX IF NOT EXISTS idx_state_events_type 
    ON state_events(transition_type, created_at DESC);

-- GIN index for metadata
CREATE INDEX IF NOT EXISTS idx_state_events_metadata 
    ON state_events USING GIN(metadata);

-- ============================================
-- Failover Events Table Indexes
-- ============================================

-- Session-based lookup
CREATE INDEX IF NOT EXISTS idx_failover_session 
    ON failover_events(session_id, created_at DESC);

-- Host-based analysis
CREATE INDEX IF NOT EXISTS idx_failover_from_host 
    ON failover_events(from_host_id, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_failover_to_host 
    ON failover_events(to_host_id, created_at DESC);

-- Success rate analysis
CREATE INDEX IF NOT EXISTS idx_failover_success 
    ON failover_events(success, created_at DESC);

-- Recent failovers (for 24h window queries)
CREATE INDEX IF NOT EXISTS idx_failover_recent 
    ON failover_events(created_at DESC) 
    WHERE created_at > NOW() - INTERVAL '24 hours';

-- ============================================
-- Handshake Challenges Table Indexes
-- ============================================

-- Challenge ID lookup
CREATE INDEX IF NOT EXISTS idx_challenges_id 
    ON handshake_challenges(challenge_id);

-- Session-based lookup
CREATE INDEX IF NOT EXISTS idx_challenges_session 
    ON handshake_challenges(session_id, created_at DESC);

-- Pending challenges
CREATE INDEX IF NOT EXISTS idx_challenges_pending 
    ON handshake_challenges(status, expires_at) 
    WHERE status = 'pending';

-- Expired challenges cleanup
CREATE INDEX IF NOT EXISTS idx_challenges_expired 
    ON handshake_challenges(expires_at) 
    WHERE status = 'pending';

-- GIN index for response data
CREATE INDEX IF NOT EXISTS idx_challenges_response 
    ON handshake_challenges USING GIN(response_data);

-- ============================================
-- Circuit Breaker Events Table Indexes
-- ============================================

-- Circuit name lookup
CREATE INDEX IF NOT EXISTS idx_circuit_events_name 
    ON circuit_breaker_events(circuit_name, created_at DESC);

-- State change analysis
CREATE INDEX IF NOT EXISTS idx_circuit_events_state_change 
    ON circuit_breaker_events(event_type, created_at DESC) 
    WHERE event_type = 'state_change';

-- Recent events
CREATE INDEX IF NOT EXISTS idx_circuit_events_recent 
    ON circuit_breaker_events(created_at DESC);

-- ============================================
-- Partial Indexes for Common Queries
-- ============================================

-- Active hosts only
CREATE INDEX IF NOT EXISTS idx_hosts_active_only 
    ON hosts(id, region, tier, model_family) 
    WHERE is_active = TRUE AND is_healthy = TRUE;

-- Terminal sessions for cleanup
CREATE INDEX IF NOT EXISTS idx_sessions_terminal 
    ON sessions(closed_at) 
    WHERE state IN ('CLOSED', 'FAILED');

-- Pending ledger entries for settlement
CREATE INDEX IF NOT EXISTS idx_ledger_pending 
    ON ledger_entries(id, session_id) 
    WHERE status = 'pending';

-- Open appeals for SLA monitoring
CREATE INDEX IF NOT EXISTS idx_appeals_sla_monitor 
    ON appeal_cases(id, sla_deadline) 
    WHERE status IN ('open', 'under_review');

-- ============================================
-- Statistics Update
-- ============================================

-- Update table statistics for query planner
ANALYZE hosts;
ANALYZE sessions;
ANALYZE ledger_entries;
ANALYZE appeal_cases;
ANALYZE audit_receipts;
ANALYZE state_events;
ANALYZE failover_events;
ANALYZE handshake_challenges;
ANALYZE circuit_breaker_events;
