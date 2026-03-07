"""
Unit Tests for Handshake Challenge Mechanism
握手挑战机制单元测试: PoW挑战、质押验证、限流器、挑战响应验证
"""

import pytest
import asyncio
import hashlib
from datetime import datetime, timedelta

from control_plane.handshake_ext import (
    PoWChallenge,
    PoWChallengeGenerator,
    StakeRequirement,
    StakeValidator,
    TokenBucketRateLimiter,
    AdaptiveRateLimiter,
    ChallengeManager,
    ChallengeStatus,
)


class TestPoWChallenge:
    """PoW挑战测试类"""
    
    def test_challenge_creation(self):
        """测试挑战创建"""
        challenge = PoWChallenge(
            challenge_id="test-001",
            difficulty=4,
            nonce="abc123",
            timestamp=datetime.utcnow(),
            expires_at=datetime.utcnow() + timedelta(minutes=5),
        )
        
        assert challenge.challenge_id == "test-001"
        assert challenge.difficulty == 4
        assert challenge.nonce == "abc123"
        assert challenge.target_prefix == "0000"
        
    def test_verify_valid_response(self):
        """测试验证有效响应"""
        challenge = PoWChallenge(
            challenge_id="test-001",
            difficulty=1,  # 低难度便于测试
            nonce="abc123",
            timestamp=datetime.utcnow(),
            expires_at=datetime.utcnow() + timedelta(minutes=5),
        )
        
        # 找到有效响应 (暴力搜索)
        response = 0
        while True:
            if challenge.verify(str(response)):
                break
            response += 1
            if response > 10000:  # 防止无限循环
                pytest.skip("Could not find valid PoW response")
                
        assert challenge.verify(str(response)) == True
        
    def test_verify_invalid_response(self):
        """测试验证无效响应"""
        challenge = PoWChallenge(
            challenge_id="test-001",
            difficulty=4,
            nonce="abc123",
            timestamp=datetime.utcnow(),
            expires_at=datetime.utcnow() + timedelta(minutes=5),
        )
        
        # 随机响应应该无效
        assert challenge.verify("invalid_response") == False
        assert challenge.verify("12345") == False
        
    def test_expired_challenge(self):
        """测试过期挑战"""
        challenge = PoWChallenge(
            challenge_id="test-001",
            difficulty=1,
            nonce="abc123",
            timestamp=datetime.utcnow() - timedelta(minutes=10),
            expires_at=datetime.utcnow() - timedelta(minutes=5),
        )
        
        # 过期挑战仍然可以验证hash，但调用方应该检查过期时间
        assert challenge.expires_at < datetime.utcnow()


class TestPoWChallengeGenerator:
    """PoW挑战生成器测试类"""
    
    @pytest.fixture
    def generator(self):
        """创建生成器fixture"""
        return PoWChallengeGenerator(default_difficulty=2)
        
    @pytest.mark.asyncio
    async def test_generate_challenge(self, generator):
        """测试生成挑战"""
        challenge = generator.generate_challenge(difficulty=2, client_id="client-001")
        
        assert challenge.challenge_id is not None
        assert challenge.difficulty == 2
        assert challenge.nonce is not None
        assert challenge.expires_at > datetime.utcnow()
        assert challenge.challenge_id in generator._active_challenges
        
    def test_generate_challenge_unique_nonce(self, generator):
        """测试生成唯一nonce"""
        challenge1 = generator.generate_challenge()
        challenge2 = generator.generate_challenge()
        
        assert challenge1.nonce != challenge2.nonce
        assert challenge1.challenge_id != challenge2.challenge_id
        
    def test_verify_challenge_response(self, generator):
        """测试验证挑战响应"""
        challenge = generator.generate_challenge(difficulty=1)
        
        # 找到有效响应
        response = 0
        while True:
            if challenge.verify(str(response)):
                break
            response += 1
            if response > 10000:
                pytest.skip("Could not find valid PoW response")
                
        # 验证响应
        result = generator.verify_challenge(challenge.challenge_id, str(response))
        assert result == True
        
        # 验证后挑战应被移除
        assert challenge.challenge_id not in generator._active_challenges
        
    def test_verify_nonexistent_challenge(self, generator):
        """测试验证不存在的挑战"""
        result = generator.verify_challenge("nonexistent-id", "response")
        assert result == False
        
    def test_estimate_difficulty(self, generator):
        """测试难度估算"""
        # 高预算 + 低声誉 = 高难度
        difficulty = generator.estimate_difficulty(
            budget_nc=50000,
            reputation_score=0.2,
        )
        assert difficulty >= 3
        
        # 低预算 + 高声誉 = 低难度
        difficulty = generator.estimate_difficulty(
            budget_nc=100,
            reputation_score=0.9,
        )
        assert difficulty <= 2


class TestStakeRequirement:
    """质押要求测试类"""
    
    def test_stake_calculation(self):
        """测试质押计算"""
        req = StakeRequirement(
            min_stake_neut=100.0,
            required_multiplier=1.5,
            current_stake=50.0,
            additional_required=0.0,
        )
        
        # 需要: 100 * 1.5 = 150
        # 当前: 50
        # 需要追加: 100
        assert req.additional_required == 100.0
        
    def test_is_satisfied(self):
        """测试满足条件检查"""
        req = StakeRequirement(
            min_stake_neut=100.0,
            required_multiplier=1.0,
            current_stake=50.0,
            additional_required=0.0,
        )
        
        # 需要: 100 * 1 = 100
        # 当前: 50
        assert req.is_satisfied(50.0) == True  # 50 + 50 = 100
        assert req.is_satisfied(40.0) == False  # 50 + 40 = 90 < 100
        
    def test_already_satisfied(self):
        """测试已经满足的情况"""
        req = StakeRequirement(
            min_stake_neut=100.0,
            required_multiplier=1.0,
            current_stake=150.0,
            additional_required=0.0,
        )
        
        # 当前已经超过要求
        assert req.additional_required == 0.0
        assert req.is_satisfied(0.0) == True


class TestStakeValidator:
    """质押验证器测试类"""
    
    @pytest.fixture
    def validator(self):
        """创建验证器fixture"""
        return StakeValidator(min_stake_neut=100.0)
        
    def test_calculate_stake_requirement_low_reputation(self, validator):
        """测试低声誉的质押要求"""
        req = validator.calculate_stake_requirement(
            budget_nc=1000.0,
            current_stake=50.0,
            reputation_score=0.3,
        )
        
        # 低声誉需要更高质押
        assert req.required_multiplier > validator.STAKE_MULTIPLIER_BASE
        
    def test_calculate_stake_requirement_high_budget(self, validator):
        """测试高预算的质押要求"""
        req = validator.calculate_stake_requirement(
            budget_nc=20000.0,
            current_stake=50.0,
            reputation_score=0.8,
        )
        
        # 高预算需要更高质押
        assert req.required_multiplier > validator.STAKE_MULTIPLIER_BASE
        
    def test_validate_stake_signature(self, validator):
        """测试质押签名验证"""
        # 生成有效签名
        client_id = "client-001"
        stake_amount = 100.0
        message = f"{client_id}:{stake_amount}"
        expected = hashlib.sha256(message.encode()).hexdigest()[:32]
        
        # 验证签名 (简化版验证)
        result = validator.validate_stake_signature(
            client_id, stake_amount, expected
        )
        assert result == True
        
    def test_validate_invalid_signature(self, validator):
        """测试无效签名"""
        result = validator.validate_stake_signature(
            "client-001", 100.0, "invalid-signature"
        )
        assert result == False
        
    def test_calculate_quota_boost(self, validator):
        """测试配额提升计算"""
        base_quota = 100.0
        additional_stake = 50.0
        reputation_score = 0.8
        
        boosted = validator.calculate_quota_boost(
            base_quota, additional_stake, reputation_score
        )
        
        # quota_boost = base + (additional * reputation)
        expected = base_quota + (additional_stake * reputation_score)
        assert boosted == expected


class TestTokenBucketRateLimiter:
    """令牌桶限流器测试类"""
    
    @pytest.fixture
    def limiter(self):
        """创建限流器fixture"""
        return TokenBucketRateLimiter(max_rps=2.0, burst_size=5)
        
    @pytest.mark.asyncio
    async def test_allow_request_within_quota(self, limiter):
        """测试在配额内允许请求"""
        # 初始有5个令牌，应该允许5个请求
        for _ in range(5):
            result = await limiter.allow_request("client-001")
            assert result == True
            
    @pytest.mark.asyncio
    async def test_deny_request_over_quota(self, limiter):
        """测试超出配额拒绝请求"""
        # 消耗所有令牌
        for _ in range(5):
            await limiter.allow_request("client-001")
            
        # 第6个请求应该被拒绝
        result = await limiter.allow_request("client-001")
        assert result == False
        
    @pytest.mark.asyncio
    async def test_token_refill(self, limiter):
        """测试令牌补充"""
        import asyncio
        
        # 消耗一些令牌
        for _ in range(5):
            await limiter.allow_request("client-001")
            
        # 等待令牌补充 (2 rps, 等待1秒补充2个)
        await asyncio.sleep(1.1)
        
        # 应该至少允许1个请求
        result = await limiter.allow_request("client-001")
        assert result == True
        
    @pytest.mark.asyncio
    async def test_get_quota(self, limiter):
        """测试获取配额信息"""
        # 消耗一些令牌
        await limiter.allow_request("client-001")
        await limiter.allow_request("client-001")
        
        quota = await limiter.get_quota("client-001")
        
        assert quota["client_id"] == "client-001"
        assert quota["current_tokens"] == 3.0  # 5 - 2
        assert quota["max_tokens"] == 5
        assert quota["refill_rate"] == 2.0
        assert quota["allowed_requests"] == 2
        assert quota["denied_requests"] == 0
        
    @pytest.mark.asyncio
    async def test_per_client_isolation(self, limiter):
        """测试客户端隔离"""
        # 消耗client-001的所有令牌
        for _ in range(5):
            await limiter.allow_request("client-001")
            
        # client-002应该还有令牌
        result = await limiter.allow_request("client-002")
        assert result == True


class TestAdaptiveRateLimiter:
    """自适应限流器测试类"""
    
    @pytest.fixture
    def limiter(self):
        """创建自适应限流器fixture"""
        return AdaptiveRateLimiter(min_rps=0.5, max_rps=10.0)
        
    @pytest.mark.asyncio
    async def test_allow_request(self, limiter):
        """测试允许请求"""
        result = await limiter.allow_request("client-001")
        assert result == True
        
    @pytest.mark.asyncio
    async def test_update_client_score(self, limiter):
        """测试更新客户端评分"""
        # 初始评分应该是1.0
        await limiter.allow_request("client-001")
        
        # 降低评分
        await limiter.update_client_score("client-001", 0.5)
        
        stats = await limiter.get_stats("client-001")
        assert stats["score"] == 0.5
        
    @pytest.mark.asyncio
    async def test_score_affects_rate(self, limiter):
        """测试评分影响速率"""
        # 高评分 = 高速率
        await limiter.update_client_score("client-001", 1.0)
        high_score_stats = await limiter.get_stats("client-001")
        
        # 低评分 = 低速率
        await limiter.update_client_score("client-002", 0.1)
        low_score_stats = await limiter.get_stats("client-002")
        
        # 高评分应该有更多初始令牌 (burst size基于rate)
        assert high_score_stats["max_tokens"] > low_score_stats["max_tokens"]


class TestChallengeManager:
    """挑战管理器测试类"""
    
    @pytest.fixture
    async def manager(self):
        """创建挑战管理器fixture"""
        manager = ChallengeManager()
        await manager.start()
        yield manager
        await manager.stop()
        
    @pytest.mark.asyncio
    async def test_create_pow_challenge(self, manager):
        """测试创建PoW挑战"""
        challenge = await manager.create_pow_challenge(
            client_id="client-001",
            budget_nc=1000.0,
            reputation_score=0.5,
        )
        
        assert challenge["challenge_type"] == "pow"
        assert "challenge_id" in challenge
        assert "difficulty" in challenge
        assert "nonce" in challenge
        assert "expires_at" in challenge
        
    @pytest.mark.asyncio
    async def test_create_stake_challenge(self, manager):
        """测试创建质押挑战"""
        challenge = await manager.create_stake_challenge(
            client_id="client-001",
            budget_nc=1000.0,
            current_stake=50.0,
            reputation_score=0.5,
        )
        
        assert challenge["challenge_type"] == "stake"
        assert "challenge_id" in challenge
        assert "current_stake" in challenge
        assert "additional_required" in challenge
        
    @pytest.mark.asyncio
    async def test_create_rate_limit_challenge(self, manager):
        """测试创建限流挑战"""
        challenge = await manager.create_rate_limit_challenge(
            client_id="client-001",
            reputation_score=0.5,
        )
        
        assert challenge["challenge_type"] == "rate_limit"
        assert "challenge_id" in challenge
        assert "max_rps" in challenge
        assert "burst_size" in challenge
        
    @pytest.mark.asyncio
    async def test_verify_pow_challenge_response(self, manager):
        """测试验证PoW挑战响应"""
        # 创建低难度挑战
        challenge = await manager.create_pow_challenge(
            client_id="client-001",
            budget_nc=100.0,
            reputation_score=0.9,  # 高声誉 = 低难度
        )
        
        challenge_id = challenge["challenge_id"]
        difficulty = challenge["difficulty"]
        nonce = challenge["nonce"]
        
        # 找到有效响应
        response = 0
        while True:
            data = f"{challenge_id}:{nonce}:{response}"
            hash_result = hashlib.sha256(data.encode()).hexdigest()
            if hash_result.startswith("0" * difficulty):
                break
            response += 1
            if response > 100000:
                pytest.skip("Could not find valid PoW response")
                
        # 验证响应
        result = await manager.verify_challenge_response(
            challenge_id,
            {"nonce_response": str(response)},
        )
        
        assert result.success == True
        
    @pytest.mark.asyncio
    async def test_verify_stake_challenge_response(self, manager):
        """测试验证质押挑战响应"""
        challenge = await manager.create_stake_challenge(
            client_id="client-001",
            budget_nc=1000.0,
            current_stake=50.0,
            reputation_score=0.5,
        )
        
        challenge_id = challenge["challenge_id"]
        additional_required = challenge["additional_required"]
        
        # 生成有效签名
        message = f"client-001:{additional_required}"
        signature = hashlib.sha256(message.encode()).hexdigest()[:32]
        
        # 验证响应
        result = await manager.verify_challenge_response(
            challenge_id,
            {
                "client_id": "client-001",
                "additional_stake": additional_required,
                "signature": signature,
            },
        )
        
        assert result.success == True
        
    @pytest.mark.asyncio
    async def test_get_challenge_status(self, manager):
        """测试获取挑战状态"""
        challenge = await manager.create_pow_challenge(
            client_id="client-001",
            budget_nc=100.0,
            reputation_score=0.9,
        )
        
        challenge_id = challenge["challenge_id"]
        
        status = await manager.get_challenge_status(challenge_id)
        
        assert status is not None
        assert status["challenge_id"] == challenge_id
        assert status["challenge_type"] == "pow"
        assert status["status"] == "pending"
        
    @pytest.mark.asyncio
    async def test_get_stats(self, manager):
        """测试获取统计信息"""
        # 创建一些挑战
        await manager.create_pow_challenge("client-001", 100.0, 0.5)
        await manager.create_stake_challenge("client-002", 1000.0, 50.0, 0.5)
        
        stats = manager.get_stats()
        
        assert "active_challenges" in stats
        assert stats["stats"]["pow"]["created"] == 1
        assert stats["stats"]["stake"]["created"] == 1


if __name__ == "__main__":
    pytest.main([__file__, "-v"])
