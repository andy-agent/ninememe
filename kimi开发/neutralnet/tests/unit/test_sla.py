"""
Test SLA Calculator - TC-100~101
"""

import pytest
from control_plane.sla_calculator import SLACalculator, SLAMetrics, SLAPenalty

class TestSLA:
    """SLA测试"""

    @pytest.fixture
    def calculator(self):
        return SLACalculator(
            availability_threshold=0.99,
            latency_threshold_ms=200,
            appeal_success_threshold=0.95,
            recovery_time_threshold_min=15,
            dispute_rate_threshold=0.05
        )

    def test_calculate_availability(self, calculator):
        """TC-100: 计算可用性"""
        metrics = calculator.calculate_sla(
            total_requests=1000,
            failed_requests=10,
            latencies=[100, 150, 200],
            appeals_total=10,
            appeals_successful=9,
            recovery_times=[5.0, 10.0],
            disputes=5
        )

        # 可用性 = 1 - 10/1000 = 0.99
        assert metrics.availability == 0.99

    def test_calculate_p95_latency(self, calculator):
        """TC-100: 计算P95延迟"""
        latencies = [i for i in range(1, 101)]  # 1-100ms

        metrics = calculator.calculate_sla(
            total_requests=100,
            failed_requests=0,
            latencies=latencies,
            appeals_total=0,
            appeals_successful=0,
            recovery_times=[],
            disputes=0
        )

        # P95 of 1-100 should be 95
        assert metrics.p95_latency_ms == 95

    def test_calculate_appeal_success_rate(self, calculator):
        """TC-100: 计算申诉成功率"""
        metrics = calculator.calculate_sla(
            total_requests=100,
            failed_requests=0,
            latencies=[100],
            appeals_total=10,
            appeals_successful=8,
            recovery_times=[],
            disputes=0
        )

        # 成功率 = 8/10 = 0.8
        assert metrics.appeal_success_rate == 0.8

    def test_availability_penalty(self, calculator):
        """TC-101: 可用性违约惩罚"""
        metrics = SLAMetrics(
            availability=0.95,  # 低于0.99
            p95_latency_ms=100,
            appeal_success_rate=1.0,
            avg_recovery_time_minutes=5.0,
            dispute_rate=0.01
        )

        penalty = calculator.calculate_penalty(metrics)

        assert penalty.downgrade_tier is True
        assert penalty.deduct_reputation == 0.1

    def test_latency_penalty(self, calculator):
        """TC-101: 延迟违约惩罚"""
        metrics = SLAMetrics(
            availability=0.99,
            p95_latency_ms=500,  # 超过200ms
            appeal_success_rate=1.0,
            avg_recovery_time_minutes=5.0,
            dispute_rate=0.01
        )

        penalty = calculator.calculate_penalty(metrics)

        assert penalty.deduct_reputation == 0.05

    def test_recovery_time_penalty(self, calculator):
        """TC-101: 恢复时长违约惩罚"""
        metrics = SLAMetrics(
            availability=0.99,
            p95_latency_ms=100,
            appeal_success_rate=1.0,
            avg_recovery_time_minutes=30.0,  # 超过15分钟
            dispute_rate=0.01
        )

        penalty = calculator.calculate_penalty(metrics)

        assert penalty.forfeit_stake_nc == 100.0

    def test_dispute_rate_penalty(self, calculator):
        """TC-101: 争议率违约惩罚"""
        metrics = SLAMetrics(
            availability=0.99,
            p95_latency_ms=100,
            appeal_success_rate=1.0,
            avg_recovery_time_minutes=5.0,
            dispute_rate=0.10  # 超过0.05
        )

        penalty = calculator.calculate_penalty(metrics)

        assert penalty.rate_limit_rps == 10.0
