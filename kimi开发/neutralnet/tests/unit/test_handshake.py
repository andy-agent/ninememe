"""
Test Economic Handshake - TC-020~022
"""

import pytest
import asyncio
from control_plane.economic_handshake import EconomicHandshake, HandshakeRequest, ChallengeType
from control_plane.error_codes import NNException, NNErrorCode

class TestHandshake:
    """经济握手测试"""

    @pytest.fixture
    def handshake(self):
        return EconomicHandshake(
            min_budget_nc=10.0,
            pow_difficulty=4,
            stake_multiplier=0.1,
            reputation_threshold=0.5
        )

    @pytest.mark.asyncio
    async def test_successful_handshake(self, handshake):
        """TC-020: 成功握手"""
        import hashlib

        client_id = "client-1"
        budget_nc = 100.0
        message = f"{client_id}:{budget_nc}"
        signature = hashlib.sha256(message.encode()).hexdigest()[:16]

        request = HandshakeRequest(
            client_id=client_id,
            budget_nc=budget_nc,
            budget_signature=signature,
            prepay_nc=50.0,
            stake_neut=100.0,
            reputation_score=0.9
        )

        result = await handshake.handshake(request)

        assert result.approved is True
        assert result.quota > 0

    @pytest.mark.asyncio
    async def test_invalid_signature(self, handshake):
        """TC-020: 无效签名被拒绝"""
        request = HandshakeRequest(
            client_id="client-1",
            budget_nc=100.0,
            budget_signature="invalid-signature",
            prepay_nc=50.0
        )

        with pytest.raises(NNException) as exc_info:
            await handshake.handshake(request)

        assert exc_info.value.code == NNErrorCode.INVALID_SIGNATURE

    @pytest.mark.asyncio
    async def test_insufficient_budget(self, handshake):
        """TC-021: 预算不足被拒绝"""
        import hashlib

        client_id = "client-1"
        budget_nc = 5.0  # 低于min_budget_nc
        message = f"{client_id}:{budget_nc}"
        signature = hashlib.sha256(message.encode()).hexdigest()[:16]

        request = HandshakeRequest(
            client_id=client_id,
            budget_nc=budget_nc,
            budget_signature=signature,
            prepay_nc=5.0
        )

        with pytest.raises(NNException) as exc_info:
            await handshake.handshake(request)

        assert exc_info.value.code == NNErrorCode.INSUFFICIENT_BUDGET

    @pytest.mark.asyncio
    async def test_quota_calculation(self, handshake):
        """TC-021: 配额计算"""
        import hashlib

        client_id = "client-1"
        budget_nc = 100.0
        prepay_nc = 50.0
        stake_neut = 100.0
        reputation_score = 0.9

        message = f"{client_id}:{budget_nc}"
        signature = hashlib.sha256(message.encode()).hexdigest()[:16]

        request = HandshakeRequest(
            client_id=client_id,
            budget_nc=budget_nc,
            budget_signature=signature,
            prepay_nc=prepay_nc,
            stake_neut=stake_neut,
            reputation_score=reputation_score
        )

        result = await handshake.handshake(request)

        # 验证配额计算: quota = (prepay + stake * 0.1) * reputation
        expected_quota = (prepay_nc + stake_neut * 0.1) * reputation_score
        assert result.quota == pytest.approx(expected_quota, rel=0.01)

    @pytest.mark.asyncio
    async def test_pow_challenge(self, handshake):
        """TC-022: 高预算低声誉触发PoW挑战"""
        import hashlib

        client_id = "client-1"
        budget_nc = 2000.0  # 高预算
        message = f"{client_id}:{budget_nc}"
        signature = hashlib.sha256(message.encode()).hexdigest()[:16]

        request = HandshakeRequest(
            client_id=client_id,
            budget_nc=budget_nc,
            budget_signature=signature,
            prepay_nc=1000.0,
            reputation_score=0.5  # 低声誉
        )

        result = await handshake.handshake(request)

        assert result.challenge_type == ChallengeType.POW
        assert "difficulty" in result.challenge_params

    @pytest.mark.asyncio
    async def test_rate_limit_challenge(self, handshake):
        """TC-022: 低声誉触发限流挑战"""
        import hashlib

        client_id = "client-1"
        budget_nc = 100.0
        message = f"{client_id}:{budget_nc}"
        signature = hashlib.sha256(message.encode()).hexdigest()[:16]

        request = HandshakeRequest(
            client_id=client_id,
            budget_nc=budget_nc,
            budget_signature=signature,
            prepay_nc=50.0,
            reputation_score=0.4  # 低于阈值
        )

        result = await handshake.handshake(request)

        assert result.challenge_type == ChallengeType.RATE_LIMIT
        assert "max_rps" in result.challenge_params
