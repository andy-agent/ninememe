"""
A2A protocol compatibility adapter for FR-014.

This module keeps a narrow Phase-1 mapping layer between A2A-style payloads
and NeutralNet session/invoke/settle payloads.
"""

from __future__ import annotations

from typing import Any, Dict


class A2AProtocolAdapter:
    """Bidirectional mapping between A2A objects and NeutralNet objects."""

    def to_neutralnet_discover(self, a2a_discover: Dict[str, Any]) -> Dict[str, Any]:
        constraints = a2a_discover.get("constraints", {})
        price = a2a_discover.get("price", {})
        return {
            "needs_residential": bool(constraints.get("needs_residential", False)),
            "needs_sha": bool(constraints.get("needs_sha", False)),
            "target_region": constraints.get("region"),
            "model_family": constraints.get("model_family"),
            "latency_budget_ms": int(constraints.get("latency_budget_ms", 800)),
            "budget_nc": float(price.get("max_budget_nc", 0.0)),
            # Keep extension passthrough for forward-compatible metadata.
            "extensions": dict(a2a_discover.get("extensions", {})),
        }

    def from_neutralnet_discover(self, discover_response: Dict[str, Any]) -> Dict[str, Any]:
        item = {
            "session_id": discover_response.get("session_id"),
            "tier": discover_response.get("tier"),
            "endpoint": discover_response.get("primary_endpoint"),
            "fallback_endpoint": discover_response.get("fallback_endpoint"),
            "estimated_latency_ms": discover_response.get("estimated_latency_ms"),
            "estimated_cost_nc": discover_response.get("estimated_cost_nc"),
        }
        metadata = discover_response.get("routing_metadata", {})
        return {
            "items": [item],
            "pagination": {"total": 1, "offset": 0, "limit": 1},
            "extensions": dict(metadata),
        }

    def to_neutralnet_invoke(self, a2a_invoke: Dict[str, Any]) -> Dict[str, Any]:
        params = a2a_invoke.get("parameters", {})
        return {
            "session_id": a2a_invoke.get("session_id"),
            "messages": list(params.get("messages", [])),
            "model": params.get("model"),
            "temperature": params.get("temperature", 0.7),
            "max_tokens": params.get("max_tokens"),
            "callback": a2a_invoke.get("callback"),
            "extensions": dict(a2a_invoke.get("extensions", {})),
        }

    def to_neutralnet_settle(self, a2a_settle: Dict[str, Any]) -> Dict[str, Any]:
        transaction = a2a_settle.get("transaction", {})
        proof = a2a_settle.get("proof", {})
        return {
            "session_id": transaction.get("session_id"),
            "reason": proof.get("reason", "a2a_settle"),
            "metadata": dict(a2a_settle.get("extensions", {})),
        }
