"""
NeutralNet Economic Handshake
经济握手: 预算签名校验、预付校验、配额计算、挑战策略
"""

from dataclasses import dataclass
from typing import Optional, Dict, Any
from enum import Enum
import hashlib
import structlog
from control_plane.error_codes import NNException, NNErrorCode

logger = structlog.get_logger()

class ChallengeType(Enum):
    """挑战类型"""
    NONE = "none"
    POW = "proof_of_work"
    ADDITIONAL_STAKE = "additional_stake"
    RATE_LIMIT = "rate_limit"

@dataclass
class HandshakeRequest:
    """握手请求"""
    client_id: str
    budget_nc: float
    budget_signature: str
    prepay_nc: float
    target_region: Optional[str] = None
    model_family: Optional[str] = None
    stake_neut: float = 0.0
    reputation_score: float = 1.0

@dataclass
class HandshakeResponse:
    """握手响应"""
    session_id: str
    quota: float
    challenge_type: ChallengeType
    challenge_params: Dict[str, Any]
    approved: bool
    reason: Optional[str] = None

class EconomicHandshake:
    """经济握手处理器"""

    def __init__(
        self,
        min_budget_nc: float = 10.0,
        pow_difficulty: int = 4,
        stake_multiplier: float = 0.1,
        reputation_threshold: float = 0.5
    ):
        self.min_budget_nc = min_budget_nc
        self.pow_difficulty = pow_difficulty
        self.stake_multiplier = stake_multiplier
        self.reputation_threshold = reputation_threshold

    def verify_budget_signature(
        self, 
        client_id: str, 
        budget_nc: float, 
        signature: str
    ) -> bool:
        """验证预算签名"""
        # 简化实现: 使用hash验证
        message = f"{client_id}:{budget_nc}"
        expected = hashlib.sha256(message.encode()).hexdigest()[:16]
        return signature == expected

    def calculate_quota(
        self, 
        prepay_nc: float,
        stake_neut: float,
        reputation_score: float
    ) -> float:
        """计算配额: quota = f(prepay_nc, stake_neut, reputation)"""
        base_quota = prepay_nc
        stake_bonus = stake_neut * self.stake_multiplier
        reputation_multiplier = max(0.5, reputation_score)

        quota = (base_quota + stake_bonus) * reputation_multiplier
        return round(quota, 2)

    def determine_challenge(
        self,
        budget_nc: float,
        prepay_nc: float,
        stake_neut: float,
        reputation_score: float
    ) -> ChallengeType:
        """确定挑战策略"""
        # 高预算低声誉 -> PoW挑战
        if budget_nc > 1000 and reputation_score < 0.7:
            return ChallengeType.POW

        # 低预付 -> 追加质押
        if prepay_nc < budget_nc * 0.3:
            return ChallengeType.ADDITIONAL_STAKE

        # 低声誉 -> 限流
        if reputation_score < self.reputation_threshold:
            return ChallengeType.RATE_LIMIT

        return ChallengeType.NONE

    async def handshake(self, request: HandshakeRequest) -> HandshakeResponse:
        """执行经济握手"""
        # 1. 验证预算签名
        if not self.verify_budget_signature(
            request.client_id,
            request.budget_nc,
            request.budget_signature
        ):
            logger.warning(
                "invalid_budget_signature",
                client_id=request.client_id
            )
            raise NNException(
                NNErrorCode.INVALID_SIGNATURE,
                "Budget signature verification failed"
            )

        # 2. 检查最低预算
        if request.budget_nc < self.min_budget_nc:
            logger.warning(
                "insufficient_budget",
                client_id=request.client_id,
                budget=request.budget_nc,
                min_required=self.min_budget_nc
            )
            raise NNException(
                NNErrorCode.INSUFFICIENT_BUDGET,
                f"Budget must be at least {self.min_budget_nc} NC"
            )

        # 3. 计算配额
        quota = self.calculate_quota(
            request.prepay_nc,
            request.stake_neut,
            request.reputation_score
        )

        # 4. 确定挑战类型
        challenge_type = self.determine_challenge(
            request.budget_nc,
            request.prepay_nc,
            request.stake_neut,
            request.reputation_score
        )

        # 5. 生成挑战参数
        challenge_params = self._generate_challenge_params(challenge_type)

        logger.info(
            "handshake_approved",
            client_id=request.client_id,
            quota=quota,
            challenge_type=challenge_type.value
        )

        return HandshakeResponse(
            session_id=self._generate_session_id(request),
            quota=quota,
            challenge_type=challenge_type,
            challenge_params=challenge_params,
            approved=True
        )

    def _generate_challenge_params(self, challenge_type: ChallengeType) -> Dict[str, Any]:
        """生成挑战参数"""
        if challenge_type == ChallengeType.POW:
            return {"difficulty": self.pow_difficulty, "nonce": "random_nonce"}
        elif challenge_type == ChallengeType.ADDITIONAL_STAKE:
            return {"required_stake": 100.0}
        elif challenge_type == ChallengeType.RATE_LIMIT:
            return {"max_rps": 1.0, "burst": 5}
        return {}

    def _generate_session_id(self, request: HandshakeRequest) -> str:
        """生成会话ID"""
        import uuid
        return str(uuid.uuid4())
