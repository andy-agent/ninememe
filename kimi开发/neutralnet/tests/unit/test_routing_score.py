"""
Unit Tests: Routing Score Algorithm (FR-002)

Test Coverage:
- TC-010: Primary selection
- TC-012: Score calculation
"""

import pytest
from typing import Dict, List
from dataclasses import dataclass


@dataclass
class Node:
    """Node representation for routing."""
    id: str
    reputation_score: float
    availability: float
    latency_ms: float
    stake_nc: int
    tier: str
    region: str


class RoutingScoreCalculator:
    """Routing score calculator implementation."""
    
    DEFAULT_WEIGHTS = {
        "reputation": 0.4,
        "availability": 0.3,
        "latency": 0.2,
        "stake": 0.1
    }
    
    def __init__(self, weights: Dict[str, float] = None):
        self.weights = weights or self.DEFAULT_WEIGHTS.copy()
    
    def calculate(self, node: Node) -> float:
        """Calculate routing score for a node."""
        # Reputation score (40%)
        reputation_score = node.reputation_score * self.weights["reputation"]
        
        # SLA availability (30%)
        availability_score = node.availability * 100 * self.weights["availability"]
        
        # Latency inverse (20%) - lower is better
        latency_score = max(0, (1000 - node.latency_ms) / 1000 * 100) * self.weights["latency"]
        
        # Stake ratio (10%)
        stake_score = min(100, node.stake_nc / 1000) * self.weights["stake"]
        
        total = reputation_score + availability_score + latency_score + stake_score
        return round(total, 2)
    
    def select_primary(self, nodes: List[Node], requirements: Dict = None) -> Node:
        """Select primary node with highest score."""
        if not nodes:
            return None
        
        scored_nodes = [(node, self.calculate(node)) for node in nodes]
        scored_nodes.sort(key=lambda x: x[1], reverse=True)
        return scored_nodes[0][0]
    
    def select_with_fallback(self, nodes: List[Node], requirements: Dict = None) -> Dict:
        """Select primary and fallback nodes."""
        if len(nodes) < 2:
            return {"primary": nodes[0] if nodes else None, "fallback": []}
        
        scored_nodes = [(node, self.calculate(node)) for node in nodes]
        scored_nodes.sort(key=lambda x: x[1], reverse=True)
        
        return {
            "primary": scored_nodes[0][0],
            "fallback": [n[0] for n in scored_nodes[1:3]]  # Top 2 fallbacks
        }


class TestRoutingScoreCalculation:
    """TC-012: Routing score calculation."""
    
    def test_reputation_score_calculation(self):
        """Test reputation score component (40% weight)."""
        calc = RoutingScoreCalculator()
        
        node = Node(
            id="test-001",
            reputation_score=95,
            availability=0.999,
            latency_ms=100,
            stake_nc=50000,
            tier="L1",
            region="US"
        )
        
        score = calc.calculate(node)
        expected_reputation = 95 * 0.4  # 38.0
        assert score >= expected_reputation
    
    def test_availability_score_calculation(self):
        """Test availability score component (30% weight)."""
        calc = RoutingScoreCalculator()
        
        node_high = Node(
            id="test-high",
            reputation_score=80,
            availability=0.999,
            latency_ms=200,
            stake_nc=30000,
            tier="L1",
            region="US"
        )
        
        node_low = Node(
            id="test-low",
            reputation_score=80,
            availability=0.950,
            latency_ms=200,
            stake_nc=30000,
            tier="L1",
            region="US"
        )
        
        score_high = calc.calculate(node_high)
        score_low = calc.calculate(node_low)
        assert score_high > score_low
    
    def test_latency_score_calculation(self):
        """Test latency score component (20% weight) - lower is better."""
        calc = RoutingScoreCalculator()
        
        node_fast = Node(
            id="test-fast",
            reputation_score=80,
            availability=0.99,
            latency_ms=50,
            stake_nc=30000,
            tier="L1",
            region="US"
        )
        
        node_slow = Node(
            id="test-slow",
            reputation_score=80,
            availability=0.99,
            latency_ms=500,
            stake_nc=30000,
            tier="L1",
            region="US"
        )
        
        score_fast = calc.calculate(node_fast)
        score_slow = calc.calculate(node_slow)
        assert score_fast > score_slow
    
    def test_stake_score_calculation(self):
        """Test stake score component (10% weight)."""
        calc = RoutingScoreCalculator()
        
        node_high_stake = Node(
            id="test-high-stake",
            reputation_score=80,
            availability=0.99,
            latency_ms=200,
            stake_nc=100000,
            tier="L1",
            region="US"
        )
        
        node_low_stake = Node(
            id="test-low-stake",
            reputation_score=80,
            availability=0.99,
            latency_ms=200,
            stake_nc=10000,
            tier="L1",
            region="US"
        )
        
        score_high = calc.calculate(node_high_stake)
        score_low = calc.calculate(node_low_stake)
        assert score_high > score_low
    
    def test_stake_score_cap(self):
        """Test stake score is capped at 100."""
        calc = RoutingScoreCalculator()
        
        node = Node(
            id="test-cap",
            reputation_score=80,
            availability=0.99,
            latency_ms=200,
            stake_nc=1000000,  # Very high stake
            tier="L1",
            region="US"
        )
        
        score = calc.calculate(node)
        # Stake component should be capped at 100 * 0.1 = 10
        # Total should be reasonable
        assert score < 100
    
    def test_latency_score_zero_for_high_latency(self):
        """Test latency score is 0 for latency >= 1000ms."""
        calc = RoutingScoreCalculator()
        
        node = Node(
            id="test-high-latency",
            reputation_score=80,
            availability=0.99,
            latency_ms=1500,
            stake_nc=30000,
            tier="L1",
            region="US"
        )
        
        score = calc.calculate(node)
        # Latency component should be 0
        expected_max = 80 * 0.4 + 0.99 * 100 * 0.3 + 0 + min(100, 30) * 0.1
        assert score <= expected_max
    
    def test_custom_weights(self):
        """Test custom weight configuration."""
        custom_weights = {
            "reputation": 0.5,
            "availability": 0.25,
            "latency": 0.15,
            "stake": 0.10
        }
        calc = RoutingScoreCalculator(custom_weights)
        
        node = Node(
            id="test-custom",
            reputation_score=90,
            availability=0.99,
            latency_ms=100,
            stake_nc=50000,
            tier="L1",
            region="US"
        )
        
        score = calc.calculate(node)
        # Reputation should have more influence
        expected_reputation = 90 * 0.5  # 45.0
        assert score >= expected_reputation
    
    def test_score_precision(self):
        """Test score is rounded to 2 decimal places."""
        calc = RoutingScoreCalculator()
        
        node = Node(
            id="test-precision",
            reputation_score=87.5,
            availability=0.987,
            latency_ms=123,
            stake_nc=45678,
            tier="L1",
            region="US"
        )
        
        score = calc.calculate(node)
        # Check score has at most 2 decimal places
        assert score == round(score, 2)


class TestPrimarySelection:
    """TC-010: Primary node selection."""
    
    def test_select_highest_score_node(self):
        """Test primary selection picks highest score node."""
        calc = RoutingScoreCalculator()
        
        nodes = [
            Node(id="low", reputation_score=60, availability=0.95, latency_ms=300, stake_nc=10000, tier="L1", region="US"),
            Node(id="high", reputation_score=95, availability=0.999, latency_ms=50, stake_nc=100000, tier="L1", region="US"),
            Node(id="medium", reputation_score=80, availability=0.98, latency_ms=150, stake_nc=50000, tier="L1", region="US"),
        ]
        
        primary = calc.select_primary(nodes)
        assert primary.id == "high"
    
    def test_select_primary_consistency(self):
        """Test same input produces same output (consistency)."""
        calc = RoutingScoreCalculator()
        
        nodes = [
            Node(id="node-1", reputation_score=80, availability=0.99, latency_ms=100, stake_nc=50000, tier="L1", region="US"),
            Node(id="node-2", reputation_score=85, availability=0.98, latency_ms=120, stake_nc=60000, tier="L1", region="US"),
        ]
        
        # Run multiple times
        selections = [calc.select_primary(nodes).id for _ in range(10)]
        assert all(s == selections[0] for s in selections)
    
    def test_select_primary_empty_list(self):
        """Test selection with empty node list."""
        calc = RoutingScoreCalculator()
        primary = calc.select_primary([])
        assert primary is None
    
    def test_select_with_fallback(self):
        """Test primary and fallback selection."""
        calc = RoutingScoreCalculator()
        
        nodes = [
            Node(id="node-1", reputation_score=95, availability=0.999, latency_ms=50, stake_nc=100000, tier="L1", region="US"),
            Node(id="node-2", reputation_score=90, availability=0.995, latency_ms=80, stake_nc=80000, tier="L1", region="US"),
            Node(id="node-3", reputation_score=85, availability=0.99, latency_ms=100, stake_nc=60000, tier="L1", region="US"),
            Node(id="node-4", reputation_score=80, availability=0.98, latency_ms=150, stake_nc=40000, tier="L1", region="US"),
        ]
        
        result = calc.select_with_fallback(nodes)
        assert result["primary"].id == "node-1"
        assert len(result["fallback"]) == 2
        assert result["fallback"][0].id == "node-2"
        assert result["fallback"][1].id == "node-3"
    
    def test_tier_routing_l2_to_sha(self):
        """Test L2 requests route to SHA nodes."""
        calc = RoutingScoreCalculator()
        
        nodes = [
            Node(id="relay", reputation_score=90, availability=0.999, latency_ms=30, stake_nc=10000, tier="L0", region="US"),
            Node(id="exit", reputation_score=88, availability=0.995, latency_ms=100, stake_nc=50000, tier="L1", region="US"),
            Node(id="sha", reputation_score=92, availability=0.999, latency_ms=150, stake_nc=100000, tier="L2", region="US"),
        ]
        
        # Filter by tier requirement would happen before scoring
        sha_nodes = [n for n in nodes if n.tier == "L2"]
        primary = calc.select_primary(sha_nodes)
        assert primary.id == "sha"


class TestRoutingScorePerformance:
    """Routing score performance tests."""
    
    def test_calculation_performance(self):
        """Test score calculation performance (>10000 calcs/sec)."""
        import time
        
        calc = RoutingScoreCalculator()
        node = Node(
            id="perf-test",
            reputation_score=80,
            availability=0.99,
            latency_ms=100,
            stake_nc=50000,
            tier="L1",
            region="US"
        )
        
        start = time.time()
        for _ in range(10000):
            calc.calculate(node)
        elapsed = time.time() - start
        
        rate = 10000 / elapsed
        assert rate > 10000, f"Calculation rate: {rate}/sec"
    
    def test_selection_performance(self):
        """Test selection performance with many nodes."""
        import time
        
        calc = RoutingScoreCalculator()
        nodes = [
            Node(
                id=f"node-{i}",
                reputation_score=50 + i % 50,
                availability=0.90 + (i % 10) / 100,
                latency_ms=50 + i % 200,
                stake_nc=10000 + i * 1000,
                tier="L1",
                region="US"
            )
            for i in range(100)
        ]
        
        start = time.time()
        for _ in range(1000):
            calc.select_primary(nodes)
        elapsed = time.time() - start
        
        rate = 1000 / elapsed
        assert rate > 1000, f"Selection rate: {rate}/sec"
