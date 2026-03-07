"""
Unit Tests: SLA Calculation (FR-011)

Test Coverage:
- TC-100: SLA metric calculation
"""

import pytest
from typing import List, Dict
from dataclasses import dataclass
from statistics import quantiles


@dataclass
class SLAMetrics:
    """SLA metrics data."""
    availability: float
    latency_p95_ms: float
    latency_p99_ms: float
    appeal_success_rate: float
    recovery_time_sec: float
    dispute_rate: float
    total_sessions: int
    failed_sessions: int


@dataclass
class SLAThresholds:
    """SLA thresholds."""
    min_availability: float = 0.995
    max_latency_p95_ms: float = 200
    max_latency_p99_ms: float = 500
    min_appeal_success_rate: float = 0.95
    max_recovery_time_sec: float = 600
    max_dispute_rate: float = 0.01


class SLACalculator:
    """SLA metrics calculator."""
    
    def calculate_availability(
        self,
        total_sessions: int,
        failed_sessions: int
    ) -> float:
        """Calculate availability percentage."""
        if total_sessions == 0:
            return 1.0
        return (total_sessions - failed_sessions) / total_sessions
    
    def calculate_latency_percentile(
        self,
        latency_samples_ms: List[float],
        percentile: float
    ) -> float:
        """Calculate latency percentile."""
        if not latency_samples_ms:
            return 0.0
        sorted_samples = sorted(latency_samples_ms)
        index = int(len(sorted_samples) * percentile / 100)
        return sorted_samples[min(index, len(sorted_samples) - 1)]
    
    def calculate_appeal_success_rate(
        self,
        total_appeals: int,
        successful_appeals: int
    ) -> float:
        """Calculate appeal success rate."""
        if total_appeals == 0:
            return 1.0
        return successful_appeals / total_appeals
    
    def calculate_recovery_time(
        self,
        recovery_times_sec: List[float]
    ) -> float:
        """Calculate average recovery time."""
        if not recovery_times_sec:
            return 0.0
        return sum(recovery_times_sec) / len(recovery_times_sec)
    
    def calculate_dispute_rate(
        self,
        total_sessions: int,
        disputed_sessions: int
    ) -> float:
        """Calculate dispute rate."""
        if total_sessions == 0:
            return 0.0
        return disputed_sessions / total_sessions
    
    def calculate_all_metrics(
        self,
        latency_samples_ms: List[float],
        total_sessions: int,
        failed_sessions: int,
        total_appeals: int,
        successful_appeals: int,
        recovery_times_sec: List[float],
        disputed_sessions: int
    ) -> SLAMetrics:
        """Calculate all SLA metrics."""
        return SLAMetrics(
            availability=self.calculate_availability(total_sessions, failed_sessions),
            latency_p95_ms=self.calculate_latency_percentile(latency_samples_ms, 95),
            latency_p99_ms=self.calculate_latency_percentile(latency_samples_ms, 99),
            appeal_success_rate=self.calculate_appeal_success_rate(
                total_appeals, successful_appeals
            ),
            recovery_time_sec=self.calculate_recovery_time(recovery_times_sec),
            dispute_rate=self.calculate_dispute_rate(total_sessions, disputed_sessions),
            total_sessions=total_sessions,
            failed_sessions=failed_sessions
        )
    
    def check_violations(
        self,
        metrics: SLAMetrics,
        thresholds: SLAThresholds
    ) -> Dict[str, bool]:
        """Check which thresholds are violated."""
        return {
            "availability": metrics.availability < thresholds.min_availability,
            "latency_p95": metrics.latency_p95_ms > thresholds.max_latency_p95_ms,
            "latency_p99": metrics.latency_p99_ms > thresholds.max_latency_p99_ms,
            "appeal_success": metrics.appeal_success_rate < thresholds.min_appeal_success_rate,
            "recovery_time": metrics.recovery_time_sec > thresholds.max_recovery_time_sec,
            "dispute_rate": metrics.dispute_rate > thresholds.max_dispute_rate,
        }


class TestSLAAvailability:
    """SLA availability calculation tests."""
    
    def test_perfect_availability(self):
        """Test 100% availability."""
        calc = SLACalculator()
        availability = calc.calculate_availability(
            total_sessions=1000,
            failed_sessions=0
        )
        assert availability == 1.0
    
    def test_zero_availability(self):
        """Test 0% availability."""
        calc = SLACalculator()
        availability = calc.calculate_availability(
            total_sessions=100,
            failed_sessions=100
        )
        assert availability == 0.0
    
    def test_partial_availability(self):
        """Test partial availability."""
        calc = SLACalculator()
        availability = calc.calculate_availability(
            total_sessions=1000,
            failed_sessions=10
        )
        assert availability == 0.99
    
    def test_availability_no_sessions(self):
        """Test availability with no sessions."""
        calc = SLACalculator()
        availability = calc.calculate_availability(
            total_sessions=0,
            failed_sessions=0
        )
        assert availability == 1.0  # Default to perfect


class TestSLALatency:
    """SLA latency calculation tests."""
    
    def test_latency_p95(self):
        """Test P95 latency calculation."""
        calc = SLACalculator()
        
        # 100 samples, P95 should be around the 95th value
        # Index = int(100 * 95 / 100) = 95, value at index 95 is 96 (0-indexed)
        samples = list(range(1, 101))  # 1, 2, 3, ..., 100
        p95 = calc.calculate_latency_percentile(samples, 95)
        assert p95 == 96  # Index 95 in 0-indexed list
    
    def test_latency_p99(self):
        """Test P99 latency calculation."""
        calc = SLACalculator()
        
        # Index = int(100 * 99 / 100) = 99, value at index 99 is 100 (0-indexed)
        samples = list(range(1, 101))
        p99 = calc.calculate_latency_percentile(samples, 99)
        assert p99 == 100  # Index 99 in 0-indexed list
    
    def test_latency_empty_samples(self):
        """Test latency with empty samples."""
        calc = SLACalculator()
        p95 = calc.calculate_latency_percentile([], 95)
        assert p95 == 0.0
    
    def test_latency_single_sample(self):
        """Test latency with single sample."""
        calc = SLACalculator()
        p95 = calc.calculate_latency_percentile([50], 95)
        assert p95 == 50


class TestSLAAppealSuccess:
    """SLA appeal success rate tests."""
    
    def test_perfect_appeal_success(self):
        """Test 100% appeal success rate."""
        calc = SLACalculator()
        rate = calc.calculate_appeal_success_rate(
            total_appeals=10,
            successful_appeals=10
        )
        assert rate == 1.0
    
    def test_zero_appeal_success(self):
        """Test 0% appeal success rate."""
        calc = SLACalculator()
        rate = calc.calculate_appeal_success_rate(
            total_appeals=10,
            successful_appeals=0
        )
        assert rate == 0.0
    
    def test_partial_appeal_success(self):
        """Test partial appeal success rate."""
        calc = SLACalculator()
        rate = calc.calculate_appeal_success_rate(
            total_appeals=10,
            successful_appeals=7
        )
        assert rate == 0.7
    
    def test_no_appeals(self):
        """Test appeal success with no appeals."""
        calc = SLACalculator()
        rate = calc.calculate_appeal_success_rate(
            total_appeals=0,
            successful_appeals=0
        )
        assert rate == 1.0  # Default to perfect


class TestSLARecoveryTime:
    """SLA recovery time tests."""
    
    def test_average_recovery_time(self):
        """Test average recovery time calculation."""
        calc = SLACalculator()
        avg = calc.calculate_recovery_time([100, 200, 300, 400, 500])
        assert avg == 300.0
    
    def test_empty_recovery_times(self):
        """Test recovery time with no incidents."""
        calc = SLACalculator()
        avg = calc.calculate_recovery_time([])
        assert avg == 0.0


class TestSLADisputeRate:
    """SLA dispute rate tests."""
    
    def test_zero_dispute_rate(self):
        """Test 0% dispute rate."""
        calc = SLACalculator()
        rate = calc.calculate_dispute_rate(
            total_sessions=1000,
            disputed_sessions=0
        )
        assert rate == 0.0
    
    def test_partial_dispute_rate(self):
        """Test partial dispute rate."""
        calc = SLACalculator()
        rate = calc.calculate_dispute_rate(
            total_sessions=1000,
            disputed_sessions=10
        )
        assert rate == 0.01


class TestSLAViolations:
    """SLA violation detection tests."""
    
    def test_availability_violation(self):
        """Test availability violation detection."""
        calc = SLACalculator()
        thresholds = SLAThresholds(min_availability=0.995)
        
        metrics = SLAMetrics(
            availability=0.99,  # Below threshold
            latency_p95_ms=100,
            latency_p99_ms=200,
            appeal_success_rate=0.98,
            recovery_time_sec=300,
            dispute_rate=0.005,
            total_sessions=1000,
            failed_sessions=10
        )
        
        violations = calc.check_violations(metrics, thresholds)
        assert violations["availability"] is True
    
    def test_latency_violation(self):
        """Test latency violation detection."""
        calc = SLACalculator()
        thresholds = SLAThresholds(max_latency_p95_ms=200)
        
        metrics = SLAMetrics(
            availability=0.999,
            latency_p95_ms=300,  # Above threshold
            latency_p99_ms=500,
            appeal_success_rate=0.98,
            recovery_time_sec=300,
            dispute_rate=0.005,
            total_sessions=1000,
            failed_sessions=1
        )
        
        violations = calc.check_violations(metrics, thresholds)
        assert violations["latency_p95"] is True
    
    def test_no_violations(self):
        """Test no violations when all metrics good."""
        calc = SLACalculator()
        thresholds = SLAThresholds()
        
        metrics = SLAMetrics(
            availability=0.999,
            latency_p95_ms=150,
            latency_p99_ms=400,
            appeal_success_rate=0.97,
            recovery_time_sec=300,
            dispute_rate=0.005,
            total_sessions=1000,
            failed_sessions=1
        )
        
        violations = calc.check_violations(metrics, thresholds)
        assert all(not v for v in violations.values())


class TestSLACalculationPerformance:
    """SLA calculation performance tests."""
    
    def test_calculation_performance(self):
        """Test SLA calculation performance (>1000 calcs/sec)."""
        import time
        
        calc = SLACalculator()
        
        latency_samples = [i % 200 + 50 for i in range(10000)]
        recovery_times = [100, 200, 300, 400, 500]
        
        start = time.time()
        for _ in range(1000):
            calc.calculate_all_metrics(
                latency_samples_ms=latency_samples,
                total_sessions=10000,
                failed_sessions=20,
                total_appeals=10,
                successful_appeals=9,
                recovery_times_sec=recovery_times,
                disputed_sessions=30
            )
        elapsed = time.time() - start
        
        rate = 1000 / elapsed
        assert rate > 1000, f"Calculation rate: {rate}/sec"
