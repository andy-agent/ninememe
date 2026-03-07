"""
TC-020 ~ TC-022: FR-003 Economic Handshake Test Cases

功能需求: FR-003 经济握手
覆盖范围: 预算签名校验、预付校验、挑战触发
"""

from dataclasses import dataclass
from typing import List, Optional


@dataclass
class TestCase:
    """Test case definition structure."""
    id: str
    name: str
    fr_id: str
    priority: str
    test_type: str
    preconditions: List[str]
    steps: List[str]
    expected_results: List[str]
    test_data: dict
    success_criteria: str
    related_defects: List[str]
    automated: bool
    automation_script: Optional[str]


# =============================================================================
# TC-020: Handshake Budget Validation
# =============================================================================

TC_020 = TestCase(
    id="TC-020",
    name="经济握手 - 预算签名校验",
    fr_id="FR-003",
    priority="P0",
    test_type="integration",
    
    preconditions=[
        "客户端已生成有效预算签名",
        "Ledger服务可查询余额",
        "Handshake接口正常运行"
    ],
    
    steps=[
        "1. 构造handshake请求，包含budget_nc和budget_signature",
        "2. 发送POST /v1/sessions/handshake",
        "3. 验证签名有效性检查",
        "4. 验证预算充足性检查",
        "5. 测试无效签名场景",
        "6. 测试预算不足场景",
        "7. 验证通过后会话状态变为ESTABLISHED"
    ],
    
    expected_results=[
        "有效签名和充足预算返回成功",
        "无效签名返回NN-4002错误",
        "预算不足返回NN-4003错误",
        "成功后会话状态ESTABLISHED",
        "预付金额被冻结",
        "校验时间<50ms"
    ],
    
    test_data={
        "valid_handshake": {
            "session_id": "test-session-001",
            "budget_nc": 120,
            "budget_signature": "valid-sig-123",
            "prepay_nc": 50,
            "client_id": "client-001"
        },
        "invalid_signature": {
            "session_id": "test-session-002",
            "budget_nc": 120,
            "budget_signature": "invalid-sig",
            "prepay_nc": 50
        },
        "insufficient_budget": {
            "session_id": "test-session-003",
            "budget_nc": 10000,
            "budget_signature": "valid-sig-456",
            "prepay_nc": 5000,
            "client_balance": 100
        }
    },
    
    success_criteria="预算校验正确通过或拒绝",
    related_defects=[],
    automated=False,
    automation_script="tests/integration/test_handshake.py::test_budget_validation"
)


# =============================================================================
# TC-021: Handshake Challenge Trigger
# =============================================================================

TC_021 = TestCase(
    id="TC-021",
    name="经济握手 - 高风险请求挑战触发",
    fr_id="FR-003",
    priority="P0",
    test_type="integration",
    
    preconditions=[
        "风控策略已配置",
        "挑战机制(PoW/追加质押/限流)已启用",
        "客户端信誉数据可查询"
    ],
    
    steps=[
        "1. 构造高风险请求(新客户端、大额预算、异常模式)",
        "2. 发送handshake请求",
        "3. 验证触发挑战响应",
        "4. 测试PoW挑战完成流程",
        "5. 测试追加质押流程",
        "6. 测试限流触发",
        "7. 验证挑战通过后可继续握手",
        "8. 验证挑战原因可追踪"
    ],
    
    expected_results=[
        "高风险请求触发挑战响应",
        "挑战类型正确(PoW/质押/限流)",
        "PoW挑战难度与风险等级匹配",
        "追加质押金额计算正确",
        "限流阈值按客户端等级配置",
        "挑战完成后握手继续",
        "挑战原因记录在审计日志"
    ],
    
    test_data={
        "high_risk_new_client": {
            "client_id": "new-client-001",
            "budget_nc": 1000,
            "client_age_days": 1,
            "expected_challenge": "pow"
        },
        "high_risk_large_budget": {
            "client_id": "existing-client-001",
            "budget_nc": 100000,
            "client_history": "good",
            "expected_challenge": "additional_stake"
        },
        "suspicious_pattern": {
            "client_id": "flagged-client-001",
            "budget_nc": 100,
            "recent_failures": 10,
            "expected_challenge": "rate_limit"
        }
    },
    
    success_criteria="挑战机制正确触发并可完成",
    related_defects=[],
    automated=False,
    automation_script="tests/integration/test_handshake.py::test_challenge_trigger"
)


# =============================================================================
# TC-022: Handshake Signature Verification
# =============================================================================

TC_022 = TestCase(
    id="TC-022",
    name="经济握手 - 签名验证算法",
    fr_id="FR-003",
    priority="P0",
    test_type="unit",
    
    preconditions=[
        "签名算法实现正确",
        "测试密钥对已生成"
    ],
    
    steps=[
        "1. 测试有效签名验证通过",
        "2. 测试篡改签名验证失败",
        "3. 测试过期签名验证失败",
        "4. 测试错误密钥签名验证失败",
        "5. 测试签名格式错误处理",
        "6. 测试重放攻击防护",
        "7. 测试性能(>1000次/秒)"
    ],
    
    expected_results=[
        "有效签名返回验证通过",
        "篡改签名返回NN-4002",
        "过期签名返回NN-4002",
        "错误密钥签名返回NN-4002",
        "格式错误返回NN-4001",
        "重放请求被拒绝",
        "验证性能>1000次/秒"
    ],
    
    test_data={
        "valid_signature": {
            "payload": {"budget_nc": 120, "timestamp": "2026-02-17T12:00:00Z"},
            "signature": "valid-ecdsa-sig",
            "public_key": "client-pub-key-001"
        },
        "tampered_signature": {
            "payload": {"budget_nc": 120, "timestamp": "2026-02-17T12:00:00Z"},
            "signature": "tampered-sig",
            "public_key": "client-pub-key-001"
        },
        "expired_signature": {
            "payload": {"budget_nc": 120, "timestamp": "2026-02-10T12:00:00Z"},
            "signature": "valid-but-expired-sig",
            "public_key": "client-pub-key-001",
            "expiration_sec": 86400
        }
    },
    
    success_criteria="签名验证算法正确且安全",
    related_defects=[],
    automated=False,
    automation_script="tests/unit/test_budget_validation.py::test_signature_verification"
)


# Export all test cases
TEST_CASES = [TC_020, TC_021, TC_022]
