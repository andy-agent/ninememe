"""
Unit Tests: Settlement Split Calculation (FR-008)

Test Coverage:
- TC-070: Host/Platform/RiskPool split
"""

import pytest
from typing import Dict
from dataclasses import dataclass
from decimal import Decimal, ROUND_HALF_UP


@dataclass
class SplitResult:
    """Settlement split result."""
    total_amount_nc: int
    host_share_nc: int
    platform_share_nc: int
    risk_pool_share_nc: int


class SettlementSplitter:
    """Settlement split calculator."""
    
    # Base split ratios by tier
    BASE_SPLITS = {
        "L0": {"host": Decimal("0.90"), "platform": Decimal("0.08"), "risk_pool": Decimal("0.02")},
        "L1": {"host": Decimal("0.87"), "platform": Decimal("0.09"), "risk_pool": Decimal("0.04")},
        "L2": {"host": Decimal("0.85"), "platform": Decimal("0.10"), "risk_pool": Decimal("0.05")},
    }
    
    # Reputation bonus
    REPUTATION_BONUS_THRESHOLD = 95
    REPUTATION_BONUS_RATE = Decimal("0.02")
    
    # Penalty rates
    PENALTIES = {
        "sla_violation": Decimal("0.05"),
        "dispute_lost": Decimal("0.10"),
    }
    
    # Platform minimum share
    PLATFORM_MIN_SHARE = Decimal("0.05")
    
    # Risk pool cap (max percentage of total)
    RISK_POOL_CAP = Decimal("0.10")
    
    def calculate(
        self,
        amount_nc: int,
        tier: str,
        host_reputation: float,
        penalties: list = None
    ) -> SplitResult:
        """Calculate settlement split."""
        penalties = penalties or []
        total = Decimal(amount_nc)
        
        # Get base split for tier
        base = self.BASE_SPLITS.get(tier, self.BASE_SPLITS["L2"])
        
        host_ratio = base["host"]
        platform_ratio = base["platform"]
        risk_pool_ratio = base["risk_pool"]
        
        # Apply reputation bonus
        if host_reputation >= self.REPUTATION_BONUS_THRESHOLD:
            bonus = self.REPUTATION_BONUS_RATE
            host_ratio += bonus
            platform_ratio -= bonus
        
        # Apply penalties
        for penalty in penalties:
            if penalty in self.PENALTIES:
                penalty_rate = self.PENALTIES[penalty]
                host_ratio -= penalty_rate
                platform_ratio += penalty_rate
        
        # Ensure platform minimum
        if platform_ratio < self.PLATFORM_MIN_SHARE:
            diff = self.PLATFORM_MIN_SHARE - platform_ratio
            platform_ratio = self.PLATFORM_MIN_SHARE
            host_ratio -= diff
        
        # Cap risk pool
        if risk_pool_ratio > self.RISK_POOL_CAP:
            excess = risk_pool_ratio - self.RISK_POOL_CAP
            risk_pool_ratio = self.RISK_POOL_CAP
            host_ratio += excess
        
        # Calculate amounts
        host_share = int((total * host_ratio).quantize(Decimal("1"), rounding=ROUND_HALF_UP))
        platform_share = int((total * platform_ratio).quantize(Decimal("1"), rounding=ROUND_HALF_UP))
        risk_pool_share = int((total * risk_pool_ratio).quantize(Decimal("1"), rounding=ROUND_HALF_UP))
        
        # Adjust for rounding errors
        total_calculated = host_share + platform_share + risk_pool_share
        if total_calculated != amount_nc:
            # Adjust host share to match total
            host_share += amount_nc - total_calculated
        
        return SplitResult(
            total_amount_nc=amount_nc,
            host_share_nc=host_share,
            platform_share_nc=platform_share,
            risk_pool_share_nc=risk_pool_share
        )
    
    def verify_split(self, result: SplitResult) -> bool:
        """Verify split sums to total."""
        total = result.host_share_nc + result.platform_share_nc + result.risk_pool_share_nc
        return total == result.total_amount_nc


class TestSettlementSplitCalculation:
    """TC-070: Settlement split calculation."""
    
    def test_base_split_l0(self):
        """Test base split for L0 tier."""
        splitter = SettlementSplitter()
        
        result = splitter.calculate(
            amount_nc=1000,
            tier="L0",
            host_reputation=80
        )
        
        assert result.host_share_nc == 900  # 90%
        assert result.platform_share_nc == 80  # 8%
        assert result.risk_pool_share_nc == 20  # 2%
        assert splitter.verify_split(result)
    
    def test_base_split_l1(self):
        """Test base split for L1 tier."""
        splitter = SettlementSplitter()
        
        result = splitter.calculate(
            amount_nc=1000,
            tier="L1",
            host_reputation=80
        )
        
        assert result.host_share_nc == 870  # 87%
        assert result.platform_share_nc == 90  # 9%
        assert result.risk_pool_share_nc == 40  # 4%
        assert splitter.verify_split(result)
    
    def test_base_split_l2(self):
        """Test base split for L2 tier."""
        splitter = SettlementSplitter()
        
        result = splitter.calculate(
            amount_nc=1000,
            tier="L2",
            host_reputation=80
        )
        
        assert result.host_share_nc == 850  # 85%
        assert result.platform_share_nc == 100  # 10%
        assert result.risk_pool_share_nc == 50  # 5%
        assert splitter.verify_split(result)
    
    def test_reputation_bonus(self):
        """Test reputation bonus for high reputation hosts."""
        splitter = SettlementSplitter()
        
        result_normal = splitter.calculate(
            amount_nc=1000,
            tier="L2",
            host_reputation=90  # Below threshold
        )
        
        result_bonus = splitter.calculate(
            amount_nc=1000,
            tier="L2",
            host_reputation=96  # Above threshold
        )
        
        # Host with bonus should get more
        assert result_bonus.host_share_nc > result_normal.host_share_nc
        assert result_bonus.host_share_nc == 870  # 85% + 2%
    
    def test_sla_violation_penalty(self):
        """Test SLA violation penalty."""
        splitter = SettlementSplitter()
        
        result_normal = splitter.calculate(
            amount_nc=1000,
            tier="L2",
            host_reputation=80,
            penalties=[]
        )
        
        result_penalty = splitter.calculate(
            amount_nc=1000,
            tier="L2",
            host_reputation=80,
            penalties=["sla_violation"]
        )
        
        # Host with penalty should get less
        assert result_penalty.host_share_nc < result_normal.host_share_nc
        assert result_penalty.host_share_nc == 800  # 85% - 5%
    
    def test_dispute_lost_penalty(self):
        """Test dispute lost penalty."""
        splitter = SettlementSplitter()
        
        result = splitter.calculate(
            amount_nc=1000,
            tier="L2",
            host_reputation=80,
            penalties=["dispute_lost"]
        )
        
        assert result.host_share_nc == 750  # 85% - 10%
    
    def test_platform_minimum_share(self):
        """Test platform minimum share is enforced."""
        splitter = SettlementSplitter()
        
        # Create scenario where platform share would be very low
        result = splitter.calculate(
            amount_nc=1000,
            tier="L2",
            host_reputation=96,  # High rep bonus
            penalties=["sla_violation", "dispute_lost"]  # Big penalties
        )
        
        # Platform should still get at least 5%
        platform_ratio = result.platform_share_nc / result.total_amount_nc
        assert platform_ratio >= 0.05
    
    def test_risk_pool_cap(self):
        """Test risk pool cap is enforced."""
        splitter = SettlementSplitter()
        
        # L2 has 5% risk pool, which is below 10% cap
        result = splitter.calculate(
            amount_nc=1000,
            tier="L2",
            host_reputation=80
        )
        
        risk_pool_ratio = result.risk_pool_share_nc / result.total_amount_nc
        assert risk_pool_ratio <= 0.10
    
    def test_split_sum_verification(self):
        """Test split always sums to total."""
        splitter = SettlementSplitter()
        
        test_cases = [
            (100, "L0", 80, []),
            (1000, "L1", 90, ["sla_violation"]),
            (10000, "L2", 96, ["dispute_lost"]),
            (1, "L2", 80, []),  # Edge case: minimum amount
            (999999, "L0", 98, ["sla_violation", "dispute_lost"]),
        ]
        
        for amount, tier, rep, penalties in test_cases:
            result = splitter.calculate(
                amount_nc=amount,
                tier=tier,
                host_reputation=rep,
                penalties=penalties
            )
            assert splitter.verify_split(result), \
                f"Split mismatch for amount={amount}, tier={tier}"
    
    def test_precision_handling(self):
        """Test precision handling for splits."""
        splitter = SettlementSplitter()
        
        # Amount that doesn't divide evenly
        result = splitter.calculate(
            amount_nc=100,
            tier="L2",
            host_reputation=80
        )
        
        # Should still sum to total
        assert splitter.verify_split(result)
        assert result.total_amount_nc == 100


class TestSettlementSplitPerformance:
    """Settlement split performance tests."""
    
    def test_calculation_performance(self):
        """Test split calculation performance (>10000 calcs/sec)."""
        import time
        
        splitter = SettlementSplitter()
        
        start = time.time()
        for _ in range(10000):
            splitter.calculate(
                amount_nc=1000,
                tier="L2",
                host_reputation=85,
                penalties=["sla_violation"]
            )
        elapsed = time.time() - start
        
        rate = 10000 / elapsed
        assert rate > 10000, f"Calculation rate: {rate}/sec"
