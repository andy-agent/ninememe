"""
Unit Tests: Quota Calculation (FR-003)

Test Coverage:
- Quota calculation based on various factors
- Quota exhaustion handling
"""

import pytest
from typing import Dict, Optional
from dataclasses import dataclass


@dataclass
class QuotaFactors:
    """Factors affecting quota calculation."""
    client_tier: str  # free, basic, premium, enterprise
    client_reputation: float
    stake_amount_nc: int
    payment_history_score: float
    usage_pattern: str  # normal, burst, consistent


class QuotaCalculator:
    """Quota calculation implementation."""
    
    BASE_QUOTAS = {
        "free": 100,
        "basic": 1000,
        "premium": 10000,
        "enterprise": 100000
    }
    
    REPUTATION_MULTIPLIERS = {
        (0, 50): 0.5,
        (50, 70): 0.8,
        (70, 85): 1.0,
        (85, 95): 1.2,
        (95, 100): 1.5
    }
    
    STAKE_BONUS_RATE = 0.001  # 0.1% per 1000 NC
    
    def calculate(self, factors: QuotaFactors) -> int:
        """Calculate quota based on factors."""
        # Base quota from tier
        base = self.BASE_QUOTAS.get(factors.client_tier, 100)
        
        # Reputation multiplier
        multiplier = 1.0
        for (low, high), mult in self.REPUTATION_MULTIPLIERS.items():
            if low <= factors.client_reputation < high:
                multiplier = mult
                break
        if factors.client_reputation >= 95:
            multiplier = 1.5
        
        # Stake bonus
        stake_bonus = factors.stake_amount_nc * self.STAKE_BONUS_RATE
        
        # Payment history adjustment
        payment_multiplier = factors.payment_history_score
        
        # Usage pattern adjustment
        usage_multiplier = {
            "normal": 1.0,
            "burst": 0.8,  # Penalize burst usage
            "consistent": 1.1  # Reward consistent usage
        }.get(factors.usage_pattern, 1.0)
        
        quota = int(base * multiplier * payment_multiplier * usage_multiplier + stake_bonus)
        return max(0, quota)
    
    def check_quota_available(
        self,
        requested_amount: int,
        quota_available: int,
        quota_used: int
    ) -> Dict:
        """Check if requested amount is within available quota."""
        quota_remaining = quota_available - quota_used
        
        if requested_amount <= quota_remaining:
            return {
                "allowed": True,
                "amount": requested_amount,
                "remaining_after": quota_remaining - requested_amount
            }
        else:
            return {
                "allowed": False,
                "amount": 0,
                "remaining": quota_remaining,
                "shortfall": requested_amount - quota_remaining
            }


class TestQuotaCalculation:
    """Quota calculation tests."""
    
    def test_base_quota_by_tier(self):
        """Test base quota varies by tier."""
        calc = QuotaCalculator()
        
        tiers = ["free", "basic", "premium", "enterprise"]
        expected_quotas = [100, 1000, 10000, 100000]
        
        for tier, expected in zip(tiers, expected_quotas):
            factors = QuotaFactors(
                client_tier=tier,
                client_reputation=80,
                stake_amount_nc=0,
                payment_history_score=1.0,
                usage_pattern="normal"
            )
            quota = calc.calculate(factors)
            assert quota == expected, f"Tier {tier} expected {expected}, got {quota}"
    
    def test_reputation_multiplier(self):
        """Test quota scales with reputation."""
        calc = QuotaCalculator()
        
        reputations = [40, 60, 80, 90, 98]
        expected_multipliers = [0.5, 0.8, 1.0, 1.2, 1.5]
        
        base_quota = 1000
        
        for rep, mult in zip(reputations, expected_multipliers):
            factors = QuotaFactors(
                client_tier="basic",
                client_reputation=rep,
                stake_amount_nc=0,
                payment_history_score=1.0,
                usage_pattern="normal"
            )
            quota = calc.calculate(factors)
            expected = int(base_quota * mult)
            assert abs(quota - expected) < 10, f"Reputation {rep} expected ~{expected}, got {quota}"
    
    def test_stake_bonus(self):
        """Test quota increases with stake."""
        calc = QuotaCalculator()
        
        factors_no_stake = QuotaFactors(
            client_tier="basic",
            client_reputation=80,
            stake_amount_nc=0,
            payment_history_score=1.0,
            usage_pattern="normal"
        )
        
        factors_with_stake = QuotaFactors(
            client_tier="basic",
            client_reputation=80,
            stake_amount_nc=10000,
            payment_history_score=1.0,
            usage_pattern="normal"
        )
        
        quota_no_stake = calc.calculate(factors_no_stake)
        quota_with_stake = calc.calculate(factors_with_stake)
        
        expected_bonus = 10000 * 0.001  # 10
        assert quota_with_stake == quota_no_stake + expected_bonus
    
    def test_payment_history_adjustment(self):
        """Test quota adjusts based on payment history."""
        calc = QuotaCalculator()
        
        factors_good = QuotaFactors(
            client_tier="basic",
            client_reputation=80,
            stake_amount_nc=0,
            payment_history_score=1.0,
            usage_pattern="normal"
        )
        
        factors_poor = QuotaFactors(
            client_tier="basic",
            client_reputation=80,
            stake_amount_nc=0,
            payment_history_score=0.8,
            usage_pattern="normal"
        )
        
        quota_good = calc.calculate(factors_good)
        quota_poor = calc.calculate(factors_poor)
        
        assert quota_good > quota_poor
    
    def test_usage_pattern_adjustment(self):
        """Test quota adjusts based on usage pattern."""
        calc = QuotaCalculator()
        
        patterns = ["normal", "burst", "consistent"]
        expected_multipliers = [1.0, 0.8, 1.1]
        
        base_quota = 1000
        
        for pattern, mult in zip(patterns, expected_multipliers):
            factors = QuotaFactors(
                client_tier="basic",
                client_reputation=80,
                stake_amount_nc=0,
                payment_history_score=1.0,
                usage_pattern=pattern
            )
            quota = calc.calculate(factors)
            expected = int(base_quota * mult)
            assert abs(quota - expected) < 10
    
    def test_quota_combined_factors(self):
        """Test quota with all factors combined."""
        calc = QuotaCalculator()
        
        factors = QuotaFactors(
            client_tier="premium",
            client_reputation=95,
            stake_amount_nc=50000,
            payment_history_score=1.0,
            usage_pattern="consistent"
        )
        
        quota = calc.calculate(factors)
        
        # Expected: 10000 * 1.5 * 1.0 * 1.1 + 50
        expected_base = 10000 * 1.5 * 1.0 * 1.1  # 16500
        expected_stake = 50
        expected = int(expected_base + expected_stake)
        
        assert quota == expected


class TestQuotaAvailability:
    """Quota availability tests."""
    
    def test_quota_available_sufficient(self):
        """Test request within quota is allowed."""
        calc = QuotaCalculator()
        
        result = calc.check_quota_available(
            requested_amount=100,
            quota_available=1000,
            quota_used=500
        )
        
        assert result["allowed"] is True
        assert result["amount"] == 100
        assert result["remaining_after"] == 400
    
    def test_quota_available_insufficient(self):
        """Test request exceeding quota is rejected."""
        calc = QuotaCalculator()
        
        result = calc.check_quota_available(
            requested_amount=600,
            quota_available=1000,
            quota_used=500
        )
        
        assert result["allowed"] is False
        assert result["remaining"] == 500
        assert result["shortfall"] == 100
    
    def test_quota_exactly_exhausted(self):
        """Test request exactly exhausting quota."""
        calc = QuotaCalculator()
        
        result = calc.check_quota_available(
            requested_amount=500,
            quota_available=1000,
            quota_used=500
        )
        
        assert result["allowed"] is True
        assert result["remaining_after"] == 0
    
    def test_quota_already_exhausted(self):
        """Test request when quota already exhausted."""
        calc = QuotaCalculator()
        
        result = calc.check_quota_available(
            requested_amount=100,
            quota_available=1000,
            quota_used=1000
        )
        
        assert result["allowed"] is False
        assert result["remaining"] == 0
        assert result["shortfall"] == 100


class TestQuotaPerformance:
    """Quota calculation performance tests."""
    
    def test_calculation_performance(self):
        """Test quota calculation performance (>10000 calcs/sec)."""
        import time
        
        calc = QuotaCalculator()
        factors = QuotaFactors(
            client_tier="premium",
            client_reputation=85,
            stake_amount_nc=10000,
            payment_history_score=1.0,
            usage_pattern="normal"
        )
        
        start = time.time()
        for _ in range(10000):
            calc.calculate(factors)
        elapsed = time.time() - start
        
        rate = 10000 / elapsed
        assert rate > 10000, f"Calculation rate: {rate}/sec"
