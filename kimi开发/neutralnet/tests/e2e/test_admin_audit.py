"""
E2E-style tests for FR-015 admin strategy audit capability.
"""

import pytest
from fastapi.testclient import TestClient

from control_plane.policy.app.main import app


@pytest.mark.e2e
@pytest.mark.fr015
@pytest.mark.tc140
class TestAdminStrategyAudit:
    """TC-140: policy change should be auditable, traceable and rollback-able."""

    def test_policy_change_audit_history_and_rollback(self):
        with TestClient(app) as client:
            create_payload = {
                "policy_id": "routing-main",
                "name": "routing strategy",
                "policy_type": "routing",
                "config": {"weight_primary": 0.7, "weight_fallback": 0.3},
                "version": "v1",
                "created_by": "admin-001",
                "active": True,
            }
            create_resp = client.post("/v1/policies", json=create_payload)
            assert create_resp.status_code == 200

            update_resp = client.patch(
                "/v1/policies/routing-main",
                json={
                    "config": {"weight_primary": 0.8, "weight_fallback": 0.2},
                    "operator_id": "admin-001",
                    "reason": "improve p95 latency",
                },
            )
            assert update_resp.status_code == 200
            update_data = update_resp.json()
            assert update_data["policy"]["config"]["weight_primary"] == 0.8
            assert update_data["audit"]["operator_id"] == "admin-001"
            assert update_data["audit"]["operation_type"] == "update"
            assert update_data["audit"]["reason"] == "improve p95 latency"
            assert update_data["audit"]["timestamp"]

            logs_resp = client.get("/v1/audit/logs?policy_id=routing-main")
            assert logs_resp.status_code == 200
            logs_data = logs_resp.json()
            assert logs_data["total"] >= 1
            assert logs_data["logs"][-1]["new_value"]["weight_primary"] == 0.8

            history_resp = client.get("/v1/policies/routing-main/history")
            assert history_resp.status_code == 200
            history_data = history_resp.json()
            assert history_data["total_versions"] >= 2
            assert history_data["versions"][0]["version"] == "v1"

            rollback_resp = client.post(
                "/v1/policies/routing-main/rollback",
                json={
                    "target_version": "v1",
                    "operator_id": "admin-002",
                    "reason": "incident rollback",
                },
            )
            assert rollback_resp.status_code == 200
            rollback_data = rollback_resp.json()
            assert rollback_data["policy"]["version"] == "v1"
            assert rollback_data["policy"]["config"]["weight_primary"] == 0.7
            assert rollback_data["audit"]["operation_type"] == "rollback"
