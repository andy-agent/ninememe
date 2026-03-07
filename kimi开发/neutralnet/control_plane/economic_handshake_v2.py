"""
NeutralNet Economic Handshake V2
经济握手V2: 完整流程实现，整合挑战机制

核心流程:
1. 预算签名校验
2. 预付校验
3. 配额计算
4. 挑战策略确定
5. 挑战生成与响应验证
6. 最终配额确认
"""

from dataclasses import dataclass, field
from typing import Dict, List, Optional, Any
from enum import Enum
from datetime import datetime
import structlog

from control_plane.error_codes import NNException, NNErrorCode
from control_plane.handshake_ext import (
    ChallengeManager,
    ChallengeResponse,
    ChallengeStatus,
)

logger = structlog.get_logger()


class HandshakeStage(Enum):
    """握手阶段"""
    INIT = "init"
    BUDGET_VERIFIED = "budget_verified"
    CHALLENGE_ISSUED = "challenge_issued"
    CHALLENGE_RESPONDED = "challenge_responded"
    COMPLETED = "completed"
    FAILED = "failed"


@dataclass
class HandshakeContext:
    """握手上下文"""
    session_id: str
    client_id: str
    stage: HandshakeStage
    budget_nc: float
    prepay_nc: float
    stake_neut: float
    reputation_score: float
    quota: float = 0.0
    challenge_id: Optional[str] = None
    challenge_type: Optional[str] = None
    challenge_response: Optional[ChallengeResponse] = None
    created_at: datetime = field(default_factory=datetime.utcnow)
    completed_at: Optional[datetime] = None
    metadata: Dict[str, Any] = field(default_factory=dict)


@dataclass
class HandshakeResult:
    """握手结果"""
    approved: bool
    session_id: str
    quota: float
    challenge_type: Optional[str]
    challenge_params: Dict[str, Any]
    stage: HandshakeStage
    message: Optional[str] = None


class EconomicHandshakeV2:
    """
    经济握手V2实现
    
    完整握手流程:
    1. init_handshake - 初始化握手，验证预算
    2. issue_challenge - 根据策略发放挑战
    3. verify_challenge - 验证挑战响应
    4. finalize_handshake - 完成握手，确认配额
    """
    
    # 配置参数
    MIN_BUDGET_NC = 10.0
    MIN_PREPAY_RATIO = 0.1  # 预付至少10%预算
    REPUTATION_THRESHOLD = 0.5
    
    def __init__(
        self,
        min_budget_nc: float = MIN_BUDGET_NC,
        min_prepay_ratio: float = MIN_PREPAY_RATIO,
    ):
        self.min_budget_nc = min_budget_nc
        self.min_prepay_ratio = min_prepay_ratio
        
        # 挑战管理器
        self.challenge_manager = ChallengeManager()
        
        # 握手上下文存储
        self._contexts: Dict[str, HandshakeContext] = {}
        
        # 统计
        self._stats = {
            "total_handshakes": 0,
            "successful_handshakes": 0,
            "failed_handshakes": 0,
            "challenge_issued": 0,
            "challenge_verified": 0,
        }
        
        logger.info("economic_handshake_v2_initialized")
        
    async def start(self):
        """启动握手服务"""
        await self.challenge_manager.start()
        logger.info("economic_handshake_v2_started")
        
    async def stop(self):
        """停止握手服务"""
        await self.challenge_manager.stop()
        logger.info("economic_handshake_v2_stopped")
        
    def _generate_session_id(self) -> str:
        """生成会话ID"""
        import uuid
        return str(uuid.uuid4())
        
    def _verify_budget_signature(
        self,
        client_id: str,
        budget_nc: float,
        signature: str,
    ) -> bool:
        """验证预算签名"""
        import hashlib
        message = f"{client_id}:{budget_nc}"
        expected = hashlib.sha256(message.encode()).hexdigest()[:16]
        return signature == expected
        
    def _calculate_quota(
        self,
        prepay_nc: float,
        stake_neut: float,
        reputation_score: float,
    ) -> float:
        """计算配额"""
        base_quota = prepay_nc
        stake_bonus = stake_neut * 0.1  # 质押倍数
        reputation_multiplier = max(0.5, reputation_score)
        
        quota = (base_quota + stake_bonus) * reputation_multiplier
        return round(quota, 2)
        
    def _determine_challenge_type(
        self,
        budget_nc: float,
        prepay_nc: float,
        stake_neut: float,
        reputation_score: float,
    ) -> Optional[str]:
        """确定挑战类型"""
        # 高预算 + 低声誉 -> PoW
        if budget_nc > 1000 and reputation_score < 0.7:
            return "pow"
            
        # 低预付比例 -> 追加质押
        prepay_ratio = prepay_nc / budget_nc if budget_nc > 0 else 0
        if prepay_ratio < self.min_prepay_ratio:
            return "stake"
            
        # 低声誉 -> 限流
        if reputation_score < self.REPUTATION_THRESHOLD:
            return "rate_limit"
            
        return None
        
    async def init_handshake(
        self,
        client_id: str,
        budget_nc: float,
        budget_signature: str,
        prepay_nc: float,
        stake_neut: float = 0.0,
        reputation_score: float = 1.0,
    ) -> HandshakeResult:
        """
        初始化握手
        
        验证预算签名和最低预算要求
        """
        self._stats["total_handshakes"] += 1
        
        # 生成会话ID
        session_id = self._generate_session_id()
        
        # 1. 验证预算签名
        if not self._verify_budget_signature(client_id, budget_nc, budget_signature):
            logger.warning(
                "invalid_budget_signature",
                client_id=client_id,
                session_id=session_id,
            )
            self._stats["failed_handshakes"] += 1
            raise NNException(
                NNErrorCode.INVALID_SIGNATURE,
                "Budget signature verification failed",
            )
            
        # 2. 检查最低预算
        if budget_nc < self.min_budget_nc:
            logger.warning(
                "insufficient_budget",
                client_id=client_id,
                budget=budget_nc,
                min_required=self.min_budget_nc,
            )
            self._stats["failed_handshakes"] += 1
            raise NNException(
                NNErrorCode.INSUFFICIENT_BUDGET,
                f"Budget must be at least {self.min_budget_nc} NC",
            )
            
        # 3. 检查预付比例
        prepay_ratio = prepay_nc / budget_nc if budget_nc > 0 else 0
        if prepay_ratio < self.min_prepay_ratio:
            logger.warning(
                "insufficient_prepay",
                client_id=client_id,
                prepay_ratio=prepay_ratio,
                min_required=self.min_prepay_ratio,
            )
            
        # 4. 计算基础配额
        base_quota = self._calculate_quota(prepay_nc, stake_neut, reputation_score)
        
        # 5. 创建握手上下文
        context = HandshakeContext(
            session_id=session_id,
            client_id=client_id,
            stage=HandshakeStage.BUDGET_VERIFIED,
            budget_nc=budget_nc,
            prepay_nc=prepay_nc,
            stake_neut=stake_neut,
            reputation_score=reputation_score,
            quota=base_quota,
        )
        
        self._contexts[session_id] = context
        
        # 6. 确定是否需要挑战
        challenge_type = self._determine_challenge_type(
            budget_nc, prepay_nc, stake_neut, reputation_score
        )
        
        logger.info(
            "handshake_initialized",
            session_id=session_id,
            client_id=client_id,
            budget_nc=budget_nc,
            quota=base_quota,
            challenge_type=challenge_type,
        )
        
        if challenge_type:
            # 需要挑战，进入挑战阶段
            return await self._issue_challenge(session_id, challenge_type)
        else:
            # 无需挑战，直接完成
            return await self._finalize_handshake(session_id)
            
    async def _issue_challenge(
        self,
        session_id: str,
        challenge_type: str,
    ) -> HandshakeResult:
        """发放挑战"""
        context = self._contexts.get(session_id)
        if not context:
            raise NNException(
                NNErrorCode.SESSION_NOT_FOUND,
                f"Handshake context not found: {session_id}",
            )
            
        # 根据类型创建挑战
        if challenge_type == "pow":
            challenge_info = await self.challenge_manager.create_pow_challenge(
                context.client_id,
                context.budget_nc,
                context.reputation_score,
            )
        elif challenge_type == "stake":
            challenge_info = await self.challenge_manager.create_stake_challenge(
                context.client_id,
                context.budget_nc,
                context.stake_neut,
                context.reputation_score,
            )
        elif challenge_type == "rate_limit":
            challenge_info = await self.challenge_manager.create_rate_limit_challenge(
                context.client_id,
                context.reputation_score,
            )
        else:
            raise NNException(
                NNErrorCode.INVALID_REQUEST,
                f"Unknown challenge type: {challenge_type}",
            )
            
        # 更新上下文
        context.stage = HandshakeStage.CHALLENGE_ISSUED
        context.challenge_id = challenge_info["challenge_id"]
        context.challenge_type = challenge_type
        
        self._stats["challenge_issued"] += 1
        
        logger.info(
            "challenge_issued",
            session_id=session_id,
            challenge_id=challenge_info["challenge_id"],
            challenge_type=challenge_type,
        )
        
        return HandshakeResult(
            approved=False,  # 等待挑战响应
            session_id=session_id,
            quota=context.quota,
            challenge_type=challenge_type,
            challenge_params=challenge_info,
            stage=context.stage,
            message="Challenge issued, awaiting response",
        )
        
    async def verify_challenge_response(
        self,
        session_id: str,
        response_data: Dict[str, Any],
    ) -> HandshakeResult:
        """
        验证挑战响应
        
        客户端完成挑战后调用此接口
        """
        context = self._contexts.get(session_id)
        if not context:
            raise NNException(
                NNErrorCode.SESSION_NOT_FOUND,
                f"Handshake context not found: {session_id}",
            )
            
        if context.stage != HandshakeStage.CHALLENGE_ISSUED:
            raise NNException(
                NNErrorCode.INVALID_STATE_TRANSITION,
                f"Invalid handshake stage: {context.stage}",
            )
            
        if not context.challenge_id:
            raise NNException(
                NNErrorCode.INTERNAL_ERROR,
                "Challenge ID not found in context",
            )
            
        # 验证挑战响应
        challenge_response = await self.challenge_manager.verify_challenge_response(
            context.challenge_id,
            response_data,
        )
        
        context.challenge_response = challenge_response
        
        if not challenge_response.success:
            context.stage = HandshakeStage.FAILED
            self._stats["failed_handshakes"] += 1
            
            logger.warning(
                "challenge_verification_failed",
                session_id=session_id,
                challenge_id=context.challenge_id,
                error=challenge_response.error_message,
            )
            
            return HandshakeResult(
                approved=False,
                session_id=session_id,
                quota=0.0,
                challenge_type=context.challenge_type,
                challenge_params={},
                stage=context.stage,
                message=f"Challenge verification failed: {challenge_response.error_message}",
            )
            
        # 挑战验证成功
        context.stage = HandshakeStage.CHALLENGE_RESPONDED
        self._stats["challenge_verified"] += 1
        
        logger.info(
            "challenge_verified",
            session_id=session_id,
            challenge_id=context.challenge_id,
        )
        
        # 完成握手
        return await self._finalize_handshake(session_id)
        
    async def _finalize_handshake(self, session_id: str) -> HandshakeResult:
        """完成握手"""
        context = self._contexts.get(session_id)
        if not context:
            raise NNException(
                NNErrorCode.SESSION_NOT_FOUND,
                f"Handshake context not found: {session_id}",
            )
            
        # 更新配额 (挑战成功后可能有额外配额)
        final_quota = context.quota
        
        if context.challenge_type == "stake" and context.challenge_response:
            # 质押挑战成功，增加配额
            additional_stake = context.challenge_response.response_data.get("additional_stake", 0.0)
            final_quota += additional_stake * context.reputation_score
            
        context.quota = round(final_quota, 2)
        context.stage = HandshakeStage.COMPLETED
        context.completed_at = datetime.utcnow()
        
        self._stats["successful_handshakes"] += 1
        
        logger.info(
            "handshake_completed",
            session_id=session_id,
            client_id=context.client_id,
            quota=context.quota,
            duration_ms=(context.completed_at - context.created_at).total_seconds() * 1000,
        )
        
        return HandshakeResult(
            approved=True,
            session_id=session_id,
            quota=context.quota,
            challenge_type=None,
            challenge_params={},
            stage=context.stage,
            message="Handshake completed successfully",
        )
        
    async def get_handshake_status(self, session_id: str) -> Optional[Dict[str, Any]]:
        """获取握手状态"""
        context = self._contexts.get(session_id)
        if not context:
            return None
            
        return {
            "session_id": session_id,
            "client_id": context.client_id,
            "stage": context.stage.value,
            "budget_nc": context.budget_nc,
            "quota": context.quota,
            "challenge_type": context.challenge_type,
            "challenge_id": context.challenge_id,
            "created_at": context.created_at.isoformat(),
            "completed_at": context.completed_at.isoformat() if context.completed_at else None,
        }
        
    def get_stats(self) -> Dict[str, Any]:
        """获取统计信息"""
        return {
            **self._stats,
            "active_contexts": len(self._contexts),
            "success_rate": (
                self._stats["successful_handshakes"] / max(self._stats["total_handshakes"], 1)
            ),
        }
        
    async def cleanup_expired_contexts(self, max_age_seconds: int = 3600):
        """清理过期上下文"""
        now = datetime.utcnow()
        expired = [
            sid for sid, ctx in self._contexts.items()
            if (now - ctx.created_at).total_seconds() > max_age_seconds
        ]
        for sid in expired:
            del self._contexts[sid]
            logger.debug("expired_context_cleaned", session_id=sid)
