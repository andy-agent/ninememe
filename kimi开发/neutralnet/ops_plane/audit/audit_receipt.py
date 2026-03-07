"""
NeutralNet Audit Receipt
审计回执: 规则哈希、配置签名、抽样探测
"""

from typing import Dict, Any, Optional
from dataclasses import dataclass
from datetime import datetime
import hashlib
import json
import structlog

logger = structlog.get_logger()

@dataclass
class RuleVersion:
    """规则版本"""
    rule_hash: str
    config_version: str
    config_signature: str
    effective_at: datetime

class AuditReceiptGenerator:
    """审计回执生成器"""

    def __init__(self):
        self._rule_registry: Dict[str, RuleVersion] = {}
        self._receipts: Dict[str, Dict] = {}

    def register_rule(
        self,
        rule_name: str,
        rule_config: Dict,
        signature: str
    ) -> str:
        """注册规则"""
        # 计算规则哈希
        config_json = json.dumps(rule_config, sort_keys=True)
        rule_hash = hashlib.sha256(config_json.encode()).hexdigest()

        version = RuleVersion(
            rule_hash=rule_hash,
            config_version=datetime.utcnow().strftime("%Y%m%d%H%M%S"),
            config_signature=signature,
            effective_at=datetime.utcnow()
        )

        self._rule_registry[rule_name] = version

        logger.info(
            "rule_registered",
            rule_name=rule_name,
            rule_hash=rule_hash[:16]
        )

        return rule_hash

    def generate_receipt(
        self,
        session_id: str,
        usage_nc: float,
        route_summary: Dict,
        rule_name: str = "default"
    ) -> Dict:
        """生成审计回执"""
        rule = self._rule_registry.get(rule_name)
        if not rule:
            raise ValueError(f"Rule {rule_name} not found")

        receipt = {
            "session_id": session_id,
            "usage_nc": usage_nc,
            "route_summary": route_summary,
            "rule_hash": rule.rule_hash,
            "config_version": rule.config_version,
            "config_signature": rule.config_signature,
            "generated_at": datetime.utcnow().isoformat(),
            "signed": False,
            "signature": None
        }

        # 生成回执签名
        receipt["signature"] = self._sign_receipt(receipt)
        receipt["signed"] = True

        self._receipts[session_id] = receipt

        logger.info("receipt_generated", session_id=session_id)

        return receipt

    def _sign_receipt(self, receipt: Dict) -> str:
        """签名回执"""
        receipt_json = json.dumps(receipt, sort_keys=True)
        return hashlib.sha256(receipt_json.encode()).hexdigest()

    def verify_receipt(self, session_id: str) -> bool:
        """验证回执"""
        receipt = self._receipts.get(session_id)
        if not receipt:
            return False

        # 验证签名（不修改原始回执）
        stored_signature = receipt.get("signature")
        payload = dict(receipt)
        payload["signed"] = False
        payload["signature"] = None
        expected_signature = self._sign_receipt(payload)
        return stored_signature == expected_signature

    def get_receipt(self, session_id: str) -> Optional[Dict]:
        """获取回执"""
        return self._receipts.get(session_id)

    def sample_probe(self, sample_rate: float = 0.01) -> list:
        """抽样探测"""
        import random

        all_sessions = list(self._receipts.keys())
        sample_size = int(len(all_sessions) * sample_rate)
        sampled = random.sample(all_sessions, min(sample_size, len(all_sessions)))

        return [self._receipts[sid] for sid in sampled]
