"""
Test Audit Receipt - TC-110~111
"""

import pytest
from ops_plane.audit.audit_receipt import AuditReceiptGenerator

class TestAuditReceipt:
    """审计回执测试"""

    @pytest.fixture
    def generator(self):
        return AuditReceiptGenerator()

    def test_register_rule(self, generator):
        """TC-110: 注册规则"""
        rule_config = {
            "routing_strategy": "lowest_latency",
            "fallback_enabled": True,
            "circuit_breaker_threshold": 0.1
        }

        rule_hash = generator.register_rule(
            rule_name="routing_v1",
            rule_config=rule_config,
            signature="sig_123456"
        )

        assert rule_hash is not None
        assert len(rule_hash) == 64  # SHA256 hex

    def test_generate_receipt(self, generator):
        """TC-110: 生成审计回执"""
        # 先注册规则
        rule_config = {"routing_strategy": "lowest_latency"}
        generator.register_rule("routing_v1", rule_config, "sig_123")

        # 生成回执
        receipt = generator.generate_receipt(
            session_id="session-1",
            usage_nc=100.0,
            route_summary={"primary": "host-1", "fallback": "host-2"},
            rule_name="routing_v1"
        )

        assert receipt["session_id"] == "session-1"
        assert receipt["usage_nc"] == 100.0
        assert receipt["signed"] is True
        assert receipt["signature"] is not None

    def test_verify_receipt(self, generator):
        """TC-111: 验证回执签名"""
        # 注册规则并生成回执
        rule_config = {"routing_strategy": "lowest_latency"}
        generator.register_rule("routing_v1", rule_config, "sig_123")

        receipt = generator.generate_receipt(
            session_id="session-1",
            usage_nc=100.0,
            route_summary={"primary": "host-1"},
            rule_name="routing_v1"
        )

        # 验证回执
        is_valid = generator.verify_receipt("session-1")

        assert is_valid is True

    def test_sample_probe(self, generator):
        """TC-111: 抽样探测"""
        # 注册规则
        rule_config = {"routing_strategy": "lowest_latency"}
        generator.register_rule("routing_v1", rule_config, "sig_123")

        # 生成多个回执
        for i in range(100):
            generator.generate_receipt(
                session_id=f"session-{i}",
                usage_nc=100.0,
                route_summary={"primary": f"host-{i}"},
                rule_name="routing_v1"
            )

        # 抽样探测 (1%)
        sampled = generator.sample_probe(sample_rate=0.01)

        # 应该抽取约1个
        assert len(sampled) >= 1
