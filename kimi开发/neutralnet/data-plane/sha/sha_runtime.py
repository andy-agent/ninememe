"""
NeutralNet SHA (Secure Hosted Agent) Runtime
托管执行: 账号池、Provider Adapter、自动failover
"""

from typing import List, Dict, Any, Optional
from dataclasses import dataclass, field
from datetime import datetime
from enum import Enum
import asyncio
import structlog
from control_plane.error_codes import NNException, NNErrorCode

logger = structlog.get_logger()

class ProviderType(Enum):
    """支持的Provider类型"""
    GPT = "gpt"
    CLAUDE = "claude"
    GEMINI = "gemini"
    KIMI = "kimi"
    DEEPSEEK = "deepseek"
    DOUBAO = "doubao"

class AccountStatus(Enum):
    """账号状态"""
    ACTIVE = "active"
    STANDBY = "standby"
    SUSPENDED = "suspended"
    BANNED = "banned"

@dataclass
class ProviderAccount:
    """Provider账号"""
    id: str
    provider: ProviderType
    api_key: str
    base_url: str
    status: AccountStatus
    is_active: bool = True
    health_score: float = 1.0
    last_used: Optional[datetime] = None
    error_count: int = 0
    metadata: Dict[str, Any] = field(default_factory=dict)

@dataclass
class AdapterRequest:
    """适配器请求"""
    model: str
    messages: List[Dict[str, str]]
    temperature: float = 0.7
    max_tokens: Optional[int] = None
    stream: bool = False

@dataclass
class AdapterResponse:
    """适配器响应"""
    id: str
    model: str
    content: str
    usage: Dict[str, int]
    latency_ms: int
    provider: ProviderType

class ProviderAdapter:
    """Provider适配器基类"""

    def __init__(self, provider: ProviderType):
        self.provider = provider

    async def invoke(self, account: ProviderAccount, request: AdapterRequest) -> AdapterResponse:
        """调用Provider"""
        raise NotImplementedError

    def map_error(self, error: Exception) -> NNException:
        """映射Provider错误到NN错误码"""
        return NNException(
            NNErrorCode.SHA_PROVIDER_ERROR,
            f"Provider {self.provider.value} error: {str(error)}"
        )

class OpenAICompatibleAdapter(ProviderAdapter):
    """OpenAI兼容适配器"""

    async def invoke(self, account: ProviderAccount, request: AdapterRequest) -> AdapterResponse:
        import uuid
        import time

        start = time.time()

        # 模拟调用
        await asyncio.sleep(0.1)

        latency_ms = int((time.time() - start) * 1000)

        return AdapterResponse(
            id=str(uuid.uuid4()),
            model=request.model,
            content=f"Mock response from {self.provider.value}",
            usage={"prompt_tokens": 10, "completion_tokens": 20, "total_tokens": 30},
            latency_ms=latency_ms,
            provider=self.provider
        )

class SHARuntime:
    """SHA运行时"""

    def __init__(self):
        self._accounts: Dict[str, ProviderAccount] = {}
        self._active_accounts: Dict[ProviderType, str] = {}
        self._standby_accounts: Dict[ProviderType, List[str]] = {}
        self._adapters: Dict[ProviderType, ProviderAdapter] = {}
        self._lock = asyncio.Lock()

        # 初始化适配器
        for provider in ProviderType:
            self._adapters[provider] = OpenAICompatibleAdapter(provider)

    async def register_account(
        self,
        provider: ProviderType,
        api_key: str,
        base_url: str,
        as_active: bool = True
    ) -> str:
        """注册账号"""
        import uuid

        account_id = str(uuid.uuid4())
        account = ProviderAccount(
            id=account_id,
            provider=provider,
            api_key=api_key,
            base_url=base_url,
            status=AccountStatus.ACTIVE if as_active else AccountStatus.STANDBY
        )

        async with self._lock:
            self._accounts[account_id] = account

            if as_active:
                self._active_accounts[provider] = account_id
            else:
                if provider not in self._standby_accounts:
                    self._standby_accounts[provider] = []
                self._standby_accounts[provider].append(account_id)

        logger.info(
            "account_registered",
            account_id=account_id,
            provider=provider.value,
            as_active=as_active
        )

        return account_id

    async def invoke(
        self,
        provider: ProviderType,
        request: AdapterRequest
    ) -> AdapterResponse:
        """执行调用"""
        async with self._lock:
            active_id = self._active_accounts.get(provider)
            if not active_id:
                raise NNException(
                    NNErrorCode.SHA_PROVIDER_ERROR,
                    f"No active account for provider {provider.value}"
                )

            account = self._accounts[active_id]

        adapter = self._adapters[provider]

        try:
            response = await adapter.invoke(account, request)
            account.last_used = datetime.utcnow()
            account.health_score = min(1.0, account.health_score + 0.01)
            return response
        except Exception as e:
            account.error_count += 1
            account.health_score = max(0.0, account.health_score - 0.1)

            # 触发failover
            if account.error_count >= 3:
                await self._failover(provider)

            raise adapter.map_error(e)

    async def _failover(self, provider: ProviderType):
        """执行failover"""
        async with self._lock:
            standby_ids = self._standby_accounts.get(provider, [])
            if not standby_ids:
                logger.error("failover_failed_no_standby", provider=provider.value)
                return

            old_active = self._active_accounts.get(provider)
            new_active = standby_ids[0]

            # 切换active账号
            self._active_accounts[provider] = new_active
            self._standby_accounts[provider] = standby_ids[1:] + [old_active] if old_active else standby_ids[1:]

            # 标记旧账号为suspended
            if old_active:
                self._accounts[old_active].status = AccountStatus.SUSPENDED

            logger.info(
                "failover_executed",
                provider=provider.value,
                old_account=old_active,
                new_account=new_active
            )

    async def get_account_health(self, account_id: str) -> Dict[str, Any]:
        """获取账号健康状态"""
        account = self._accounts.get(account_id)
        if not account:
            return {}

        return {
            "id": account.id,
            "provider": account.provider.value,
            "status": account.status.value,
            "health_score": account.health_score,
            "error_count": account.error_count,
            "last_used": account.last_used.isoformat() if account.last_used else None
        }
