"""
NeutralNet Economic Handshake Extensions
经济握手扩展: PoW挑战、追加质押验证、限流器、挑战响应验证

核心特性:
1. PoW挑战: 可配置难度、nonce验证、防重放
2. 追加质押: 动态计算、验证签名、更新配额
3. 限流器: 令牌桶算法、burst支持、自适应调整
4. 挑战响应: 完整验证流程、状态跟踪、超时处理
"""

from dataclasses import dataclass, field
from typing import Dict, List, Optional, Callable, Any, Set
from enum import Enum, auto
from datetime import datetime, timedelta
import asyncio
import hashlib
import secrets
import structlog
from collections import defaultdict
import time

from control_plane.error_codes import NNException, NNErrorCode

logger = structlog.get_logger()


class ChallengeStatus(Enum):
    """挑战状态"""
    PENDING = "pending"           # 等待响应
    RESPONDED = "responded"       # 已响应
    VERIFIED = "verified"         # 已验证
    EXPIRED = "expired"           # 已过期
    FAILED = "failed"             # 验证失败


class RateLimitStrategy(Enum):
    """限流策略"""
    TOKEN_BUCKET = "token_bucket"     # 令牌桶
    SLIDING_WINDOW = "sliding_window" # 滑动窗口
    ADAPTIVE = "adaptive"             # 自适应


@dataclass
class PoWChallenge:
    """PoW挑战"""
    challenge_id: str
    difficulty: int              # 难度 (前导零数量)
    nonce: str                   # 服务端nonce
    timestamp: datetime
    expires_at: datetime
    target_prefix: str           # 目标前缀 (difficulty个0)
    
    def __post_init__(self):
        self.target_prefix = "0" * self.difficulty
        
    def verify(self, response: str) -> bool:
        """验证PoW响应"""
        # 计算hash: challenge_id + nonce + response
        data = f"{self.challenge_id}:{self.nonce}:{response}"
        hash_result = hashlib.sha256(data.encode()).hexdigest()
        return hash_result.startswith(self.target_prefix)


@dataclass
class StakeRequirement:
    """质押要求"""
    min_stake_neut: float        # 最小质押
    required_multiplier: float   # 所需倍数
    current_stake: float         # 当前质押
    additional_required: float   # 需要追加的质押
    
    def __post_init__(self):
        required = self.min_stake_neut * self.required_multiplier
        self.additional_required = max(0, required - self.current_stake)
        
    def is_satisfied(self, additional_stake: float) -> bool:
        """检查是否满足要求"""
        return self.current_stake + additional_stake >= self.min_stake_neut * self.required_multiplier


@dataclass
class RateLimitConfig:
    """限流配置"""
    max_rps: float               # 最大请求/秒
    burst_size: int              # 突发容量
    strategy: RateLimitStrategy = RateLimitStrategy.TOKEN_BUCKET
    
    # 自适应配置
    adaptive_min_rps: float = 0.1
    adaptive_max_rps: float = 100.0
    adaptive_adjustment_factor: float = 0.1


@dataclass
class ChallengeResponse:
    """挑战响应"""
    challenge_id: str
    challenge_type: str
    response_data: Dict[str, Any]
    responded_at: datetime
    verified_at: Optional[datetime] = None
    success: bool = False
    error_message: Optional[str] = None


@dataclass
class ActiveChallenge:
    """活跃挑战"""
    challenge: Any               # PoWChallenge or StakeRequirement
    challenge_type: str
    status: ChallengeStatus
    created_at: datetime
    expires_at: datetime
    responded_at: Optional[datetime] = None
    response: Optional[ChallengeResponse] = None
    retry_count: int = 0


class PoWChallengeGenerator:
    """
    PoW挑战生成器
    
    生成和验证工作量证明挑战
    - 可配置难度 (1-6)
    - 防重放攻击
    - 超时过期
    """
    
    DEFAULT_DIFFICULTY = 4
    CHALLENGE_TIMEOUT_SECONDS = 300  # 5分钟超时
    MAX_DIFFICULTY = 6
    MIN_DIFFICULTY = 1
    
    def __init__(self, default_difficulty: int = DEFAULT_DIFFICULTY):
        self.default_difficulty = min(max(default_difficulty, self.MIN_DIFFICULTY), self.MAX_DIFFICULTY)
        self._active_challenges: Dict[str, PoWChallenge] = {}
        self._used_nonces: Set[str] = set()
        self._cleanup_task: Optional[asyncio.Task] = None
        self._running = False
        
    async def start(self):
        """启动清理任务"""
        self._running = True
        self._cleanup_task = asyncio.create_task(self._cleanup_loop())
        
    async def stop(self):
        """停止清理任务"""
        self._running = False
        if self._cleanup_task:
            self._cleanup_task.cancel()
            
    async def _cleanup_loop(self):
        """清理过期挑战"""
        while self._running:
            try:
                await asyncio.sleep(60)  # 每分钟清理
                now = datetime.utcnow()
                expired = [
                    cid for cid, challenge in self._active_challenges.items()
                    if challenge.expires_at < now
                ]
                for cid in expired:
                    del self._active_challenges[cid]
                    logger.debug("expired_challenge_cleaned", challenge_id=cid)
            except asyncio.CancelledError:
                break
            except Exception as e:
                logger.error("cleanup_error", error=str(e))
                
    def generate_challenge(
        self,
        difficulty: Optional[int] = None,
        client_id: Optional[str] = None,
    ) -> PoWChallenge:
        """生成PoW挑战"""
        diff = difficulty or self.default_difficulty
        diff = min(max(diff, self.MIN_DIFFICULTY), self.MAX_DIFFICULTY)
        
        # 生成唯一nonce
        nonce = secrets.token_hex(16)
        while nonce in self._used_nonces:
            nonce = secrets.token_hex(16)
        self._used_nonces.add(nonce)
        
        # 生成挑战ID
        challenge_id = hashlib.sha256(
            f"{client_id or 'anon'}:{nonce}:{time.time()}".encode()
        ).hexdigest()[:16]
        
        now = datetime.utcnow()
        challenge = PoWChallenge(
            challenge_id=challenge_id,
            difficulty=diff,
            nonce=nonce,
            timestamp=now,
            expires_at=now + timedelta(seconds=self.CHALLENGE_TIMEOUT_SECONDS),
            target_prefix="0" * diff,
        )
        
        self._active_challenges[challenge_id] = challenge
        
        logger.info(
            "pow_challenge_generated",
            challenge_id=challenge_id,
            difficulty=diff,
            client_id=client_id,
        )
        
        return challenge
        
    def verify_challenge(self, challenge_id: str, response: str) -> bool:
        """验证PoW挑战响应"""
        challenge = self._active_challenges.get(challenge_id)
        if not challenge:
            logger.warning("challenge_not_found", challenge_id=challenge_id)
            return False
            
        # 检查是否过期
        if challenge.expires_at < datetime.utcnow():
            logger.warning("challenge_expired", challenge_id=challenge_id)
            del self._active_challenges[challenge_id]
            return False
            
        # 验证响应
        is_valid = challenge.verify(response)
        
        if is_valid:
            # 验证成功，移除挑战
            del self._active_challenges[challenge_id]
            logger.info("pow_challenge_verified", challenge_id=challenge_id)
        else:
            logger.warning(
                "pow_challenge_failed",
                challenge_id=challenge_id,
                response=response[:20] if response else None,
            )
            
        return is_valid
        
    def get_challenge(self, challenge_id: str) -> Optional[PoWChallenge]:
        """获取挑战信息"""
        return self._active_challenges.get(challenge_id)
        
    def estimate_difficulty(
        self,
        budget_nc: float,
        reputation_score: float,
    ) -> int:
        """
        根据预算和声誉估算难度
        
        高预算 + 低声誉 = 更高难度
        """
        base_difficulty = self.MIN_DIFFICULTY
        
        # 预算因子
        if budget_nc > 10000:
            base_difficulty += 2
        elif budget_nc > 1000:
            base_difficulty += 1
            
        # 声誉因子
        if reputation_score < 0.3:
            base_difficulty += 2
        elif reputation_score < 0.5:
            base_difficulty += 1
            
        return min(base_difficulty, self.MAX_DIFFICULTY)


class StakeValidator:
    """
    质押验证器
    
    验证追加质押，更新配额
    """
    
    MIN_STAKE_NEUT = 100.0       # 最小质押
    STAKE_MULTIPLIER_BASE = 0.1  # 基础质押倍数
    
    def __init__(self, min_stake_neut: float = MIN_STAKE_NEUT):
        self.min_stake_neut = min_stake_neut
        
    def calculate_stake_requirement(
        self,
        budget_nc: float,
        current_stake: float,
        reputation_score: float,
    ) -> StakeRequirement:
        """计算质押要求"""
        # 低声誉需要更高质押
        multiplier = self.STAKE_MULTIPLIER_BASE
        if reputation_score < 0.5:
            multiplier *= 2
        elif reputation_score < 0.7:
            multiplier *= 1.5
            
        # 高预算需要更高质押
        if budget_nc > 10000:
            multiplier *= 2
        elif budget_nc > 1000:
            multiplier *= 1.5
            
        return StakeRequirement(
            min_stake_neut=self.min_stake_neut,
            required_multiplier=multiplier,
            current_stake=current_stake,
            additional_required=0.0,
        )
        
    def validate_stake_signature(
        self,
        client_id: str,
        stake_amount: float,
        signature: str,
        public_key: Optional[str] = None,
    ) -> bool:
        """验证质押签名"""
        # 简化版: 使用hash验证
        message = f"{client_id}:{stake_amount}"
        expected = hashlib.sha256(message.encode()).hexdigest()[:32]
        
        # 实际实现中应该使用ECDSA或Ed25519签名验证
        is_valid = signature.startswith(expected[:16])
        
        logger.debug(
            "stake_signature_validation",
            client_id=client_id,
            valid=is_valid,
        )
        
        return is_valid
        
    def calculate_quota_boost(
        self,
        base_quota: float,
        additional_stake: float,
        reputation_score: float,
    ) -> float:
        """
        计算质押带来的配额提升
        
        quota_boost = base_quota + (additional_stake * reputation_multiplier)
        """
        reputation_multiplier = max(0.5, reputation_score)
        boost = additional_stake * reputation_multiplier
        
        return base_quota + boost


class TokenBucketRateLimiter:
    """
    令牌桶限流器
    
    实现令牌桶算法，支持:
    - 固定速率填充
    - 突发容量
    - 自适应调整
    """
    
    def __init__(
        self,
        max_rps: float = 1.0,
        burst_size: int = 5,
        strategy: RateLimitStrategy = RateLimitStrategy.TOKEN_BUCKET,
    ):
        self.max_rps = max_rps
        self.burst_size = burst_size
        self.strategy = strategy
        
        # 令牌桶状态
        self._tokens: Dict[str, float] = defaultdict(lambda: float(burst_size))
        self._last_update: Dict[str, float] = defaultdict(float)
        
        # 统计
        self._allowed: Dict[str, int] = defaultdict(int)
        self._denied: Dict[str, int] = defaultdict(int)
        
        # 锁
        self._lock = asyncio.Lock()
        
    async def allow_request(self, client_id: str) -> bool:
        """检查是否允许请求"""
        async with self._lock:
            now = time.time()
            
            # 计算新令牌
            last_update = self._last_update[client_id]
            time_passed = now - last_update
            new_tokens = time_passed * self.max_rps
            
            # 更新令牌数
            current_tokens = min(
                self._tokens[client_id] + new_tokens,
                self.burst_size,
            )
            
            # 检查是否有足够令牌
            if current_tokens >= 1:
                self._tokens[client_id] = current_tokens - 1
                self._last_update[client_id] = now
                self._allowed[client_id] += 1
                return True
            else:
                self._tokens[client_id] = current_tokens
                self._last_update[client_id] = now
                self._denied[client_id] += 1
                return False
                
    async def get_quota(self, client_id: str) -> Dict[str, Any]:
        """获取配额信息"""
        async with self._lock:
            now = time.time()
            last_update = self._last_update[client_id]
            time_passed = now - last_update
            new_tokens = time_passed * self.max_rps
            current_tokens = min(
                self._tokens[client_id] + new_tokens,
                self.burst_size,
            )
            
            return {
                "client_id": client_id,
                "current_tokens": round(current_tokens, 2),
                "max_tokens": self.burst_size,
                "refill_rate": self.max_rps,
                "allowed_requests": self._allowed[client_id],
                "denied_requests": self._denied[client_id],
            }
            
    def update_rate(self, client_id: str, new_max_rps: float):
        """更新速率限制"""
        self.max_rps = new_max_rps
        logger.info("rate_limit_updated", client_id=client_id, new_max_rps=new_max_rps)
        
    def reset(self, client_id: str):
        """重置限流器"""
        self._tokens[client_id] = float(self.burst_size)
        self._last_update[client_id] = time.time()
        self._allowed[client_id] = 0
        self._denied[client_id] = 0


class AdaptiveRateLimiter:
    """
    自适应限流器
    
    根据系统负载和客户端行为动态调整限流
    """
    
    def __init__(
        self,
        min_rps: float = 0.1,
        max_rps: float = 100.0,
        adjustment_factor: float = 0.1,
    ):
        self.min_rps = min_rps
        self.max_rps = max_rps
        self.adjustment_factor = adjustment_factor
        
        self._limiters: Dict[str, TokenBucketRateLimiter] = {}
        self._client_scores: Dict[str, float] = defaultdict(lambda: 1.0)
        self._lock = asyncio.Lock()
        
    async def allow_request(self, client_id: str) -> bool:
        """检查是否允许请求"""
        async with self._lock:
            if client_id not in self._limiters:
                # 根据评分创建限流器
                score = self._client_scores[client_id]
                max_rps = self._calculate_rate(score)
                self._limiters[client_id] = TokenBucketRateLimiter(
                    max_rps=max_rps,
                    burst_size=int(max_rps * 5),
                )
                
            limiter = self._limiters[client_id]
            return await limiter.allow_request(client_id)
            
    def _calculate_rate(self, score: float) -> float:
        """根据评分计算速率"""
        # 评分越高，速率越高
        rate = self.min_rps + (self.max_rps - self.min_rps) * score
        return min(max(rate, self.min_rps), self.max_rps)
        
    async def update_client_score(self, client_id: str, new_score: float):
        """更新客户端评分"""
        async with self._lock:
            self._client_scores[client_id] = min(max(new_score, 0.0), 1.0)
            
            # 更新限流器
            if client_id in self._limiters:
                new_rate = self._calculate_rate(new_score)
                self._limiters[client_id].update_rate(client_id, new_rate)
                
    async def get_stats(self, client_id: str) -> Dict[str, Any]:
        """获取统计信息"""
        async with self._lock:
            limiter = self._limiters.get(client_id)
            if limiter:
                quota = await limiter.get_quota(client_id)
                quota["score"] = self._client_scores[client_id]
                return quota
            return {"client_id": client_id, "score": self._client_scores[client_id]}


class ChallengeManager:
    """
    挑战管理器
    
    统一管理所有类型的挑战:
    - PoW挑战
    - 追加质押挑战
    - 限流挑战
    
    提供完整的挑战生命周期管理
    """
    
    CHALLENGE_TIMEOUT_SECONDS = 300  # 5分钟超时
    MAX_RETRY_COUNT = 3
    
    def __init__(self):
        self.pow_generator = PoWChallengeGenerator()
        self.stake_validator = StakeValidator()
        self.rate_limiter = AdaptiveRateLimiter()
        
        # 活跃挑战
        self._active_challenges: Dict[str, ActiveChallenge] = {}
        
        # 统计
        self._challenge_stats: Dict[str, Dict[str, int]] = defaultdict(lambda: defaultdict(int))
        
        # 锁
        self._lock = asyncio.Lock()
        
    async def start(self):
        """启动挑战管理器"""
        await self.pow_generator.start()
        logger.info("challenge_manager_started")
        
    async def stop(self):
        """停止挑战管理器"""
        await self.pow_generator.stop()
        logger.info("challenge_manager_stopped")
        
    async def create_pow_challenge(
        self,
        client_id: str,
        budget_nc: float,
        reputation_score: float,
    ) -> Dict[str, Any]:
        """创建PoW挑战"""
        difficulty = self.pow_generator.estimate_difficulty(budget_nc, reputation_score)
        challenge = self.pow_generator.generate_challenge(difficulty, client_id)
        
        active = ActiveChallenge(
            challenge=challenge,
            challenge_type="pow",
            status=ChallengeStatus.PENDING,
            created_at=datetime.utcnow(),
            expires_at=challenge.expires_at,
        )
        
        async with self._lock:
            self._active_challenges[challenge.challenge_id] = active
            self._challenge_stats["pow"]["created"] += 1
            
        return {
            "challenge_id": challenge.challenge_id,
            "challenge_type": "pow",
            "difficulty": challenge.difficulty,
            "nonce": challenge.nonce,
            "target_prefix": challenge.target_prefix,
            "expires_at": challenge.expires_at.isoformat(),
        }
        
    async def create_stake_challenge(
        self,
        client_id: str,
        budget_nc: float,
        current_stake: float,
        reputation_score: float,
    ) -> Dict[str, Any]:
        """创建质押挑战"""
        requirement = self.stake_validator.calculate_stake_requirement(
            budget_nc, current_stake, reputation_score
        )
        
        challenge_id = hashlib.sha256(
            f"stake:{client_id}:{time.time()}".encode()
        ).hexdigest()[:16]
        
        active = ActiveChallenge(
            challenge=requirement,
            challenge_type="stake",
            status=ChallengeStatus.PENDING,
            created_at=datetime.utcnow(),
            expires_at=datetime.utcnow() + timedelta(seconds=self.CHALLENGE_TIMEOUT_SECONDS),
        )
        
        async with self._lock:
            self._active_challenges[challenge_id] = active
            self._challenge_stats["stake"]["created"] += 1
            
        return {
            "challenge_id": challenge_id,
            "challenge_type": "stake",
            "current_stake": current_stake,
            "additional_required": requirement.additional_required,
            "min_stake_neut": requirement.min_stake_neut,
            "required_multiplier": requirement.required_multiplier,
            "expires_at": active.expires_at.isoformat(),
        }
        
    async def create_rate_limit_challenge(
        self,
        client_id: str,
        reputation_score: float,
    ) -> Dict[str, Any]:
        """创建限流挑战"""
        # 根据声誉设置初始速率
        initial_rps = 0.5 + reputation_score * 9.5  # 0.5 - 10 rps
        
        await self.rate_limiter.update_client_score(client_id, reputation_score)
        
        challenge_id = hashlib.sha256(
            f"ratelimit:{client_id}:{time.time()}".encode()
        ).hexdigest()[:16]
        
        config = RateLimitConfig(
            max_rps=initial_rps,
            burst_size=int(initial_rps * 5),
        )
        
        active = ActiveChallenge(
            challenge=config,
            challenge_type="rate_limit",
            status=ChallengeStatus.PENDING,
            created_at=datetime.utcnow(),
            expires_at=datetime.utcnow() + timedelta(seconds=self.CHALLENGE_TIMEOUT_SECONDS),
        )
        
        async with self._lock:
            self._active_challenges[challenge_id] = active
            self._challenge_stats["rate_limit"]["created"] += 1
            
        return {
            "challenge_id": challenge_id,
            "challenge_type": "rate_limit",
            "max_rps": config.max_rps,
            "burst_size": config.burst_size,
            "expires_at": active.expires_at.isoformat(),
        }
        
    async def verify_challenge_response(
        self,
        challenge_id: str,
        response_data: Dict[str, Any],
    ) -> ChallengeResponse:
        """验证挑战响应"""
        async with self._lock:
            active = self._active_challenges.get(challenge_id)
            
        if not active:
            return ChallengeResponse(
                challenge_id=challenge_id,
                challenge_type="unknown",
                response_data=response_data,
                responded_at=datetime.utcnow(),
                success=False,
                error_message="Challenge not found or expired",
            )
            
        # 检查是否过期
        if active.expires_at < datetime.utcnow():
            active.status = ChallengeStatus.EXPIRED
            return ChallengeResponse(
                challenge_id=challenge_id,
                challenge_type=active.challenge_type,
                response_data=response_data,
                responded_at=datetime.utcnow(),
                success=False,
                error_message="Challenge expired",
            )
            
        # 根据挑战类型验证
        if active.challenge_type == "pow":
            success = self._verify_pow_response(active, response_data)
        elif active.challenge_type == "stake":
            success = self._verify_stake_response(active, response_data)
        elif active.challenge_type == "rate_limit":
            success = await self._verify_rate_limit_response(active, response_data)
        else:
            success = False
            
        # 更新状态
        active.status = ChallengeStatus.VERIFIED if success else ChallengeStatus.FAILED
        active.responded_at = datetime.utcnow()
        
        response = ChallengeResponse(
            challenge_id=challenge_id,
            challenge_type=active.challenge_type,
            response_data=response_data,
            responded_at=active.responded_at,
            verified_at=datetime.utcnow(),
            success=success,
            error_message=None if success else "Verification failed",
        )
        active.response = response
        
        # 更新统计
        async with self._lock:
            self._challenge_stats[active.challenge_type]["verified" if success else "failed"] += 1
            
        logger.info(
            "challenge_response_verified",
            challenge_id=challenge_id,
            challenge_type=active.challenge_type,
            success=success,
        )
        
        return response
        
    def _verify_pow_response(self, active: ActiveChallenge, response_data: Dict[str, Any]) -> bool:
        """验证PoW响应"""
        challenge = active.challenge
        response = response_data.get("nonce_response", "")
        return self.pow_generator.verify_challenge(challenge.challenge_id, response)
        
    def _verify_stake_response(self, active: ActiveChallenge, response_data: Dict[str, Any]) -> bool:
        """验证质押响应"""
        requirement = active.challenge
        additional_stake = response_data.get("additional_stake", 0.0)
        signature = response_data.get("signature", "")
        client_id = response_data.get("client_id", "")
        
        # 验证签名
        if not self.stake_validator.validate_stake_signature(
            client_id, additional_stake, signature
        ):
            return False
            
        # 验证质押金额
        return requirement.is_satisfied(additional_stake)
        
    async def _verify_rate_limit_response(
        self,
        active: ActiveChallenge,
        response_data: Dict[str, Any],
    ) -> bool:
        """验证限流响应"""
        client_id = response_data.get("client_id", "")
        # 限流挑战主要是设置限流器，总是成功
        return True
        
    async def get_challenge_status(self, challenge_id: str) -> Optional[Dict[str, Any]]:
        """获取挑战状态"""
        active = self._active_challenges.get(challenge_id)
        if not active:
            return None
            
        return {
            "challenge_id": challenge_id,
            "challenge_type": active.challenge_type,
            "status": active.status.value,
            "created_at": active.created_at.isoformat(),
            "expires_at": active.expires_at.isoformat(),
            "responded_at": active.responded_at.isoformat() if active.responded_at else None,
            "retry_count": active.retry_count,
        }
        
    def get_stats(self) -> Dict[str, Any]:
        """获取统计信息"""
        return {
            "active_challenges": len(self._active_challenges),
            "stats": dict(self._challenge_stats),
        }
