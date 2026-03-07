"""
TC-110 ~ TC-111: FR-012 Audit Receipt Verification Test Cases

功能需求: FR-012 可验证执行与审计回执
覆盖范围: 回执生成、签名验证、规则追溯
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
# TC-110: Audit Receipt Generation
# =============================================================================

TC_110 = TestCase(
    id="TC-110",
    name="审计回执 - 生成与签名",
    fr_id="FR-012",
    priority="P1",
    test_type="integration",
    
    preconditions=[
        "会话已完成",
        "规则版本已登记",
        "签名密钥已配置"
    ],
    
    steps=[
        "1. 完成一个完整会话生命周期",
        "2. 调用回执生成接口",
        "3. 验证回执包含所有必需字段",
        "4. 验证规则版本和哈希正确",
        "5. 验证配置签名正确",
        "6. 验证回执签名生成",
        "7. 测试批量回执生成",
        "8. 验证回执存储和查询"
    ],
    
    expected_results=[
        "回执包含session_id/usage_nc/route_summary",
        "规则版本和哈希正确",
        "配置签名有效",
        "回执签名生成成功",
        "批量生成性能达标",
        "回执可存储和查询",
        "回执不可篡改"
    ],
    
    test_data={
        "receipt_fields": [
            "session_id", "usage_nc", "route_summary",
            "rule_version", "rule_hash", "config_signature",
            "timestamp", "signed", "signature"
        ],
        "rule_registry": {
            "current_version": "v23.0",
            "hash_algorithm": "sha256"
        },
        "signature_config": {
            "algorithm": "ECDSA",
            "key_id": "audit-key-001"
        }
    },
    
    success_criteria="任意会话可追溯规则版本",
    related_defects=[],
    automated=False,
    automation_script="tests/integration/test_audit.py::test_receipt_generation"
)


# =============================================================================
# TC-111: Audit Receipt Verification
# =============================================================================

TC_111 = TestCase(
    id="TC-111",
    name="审计回执 - 签名校验",
    fr_id="FR-012",
    priority="P1",
    test_type="unit",
    
    preconditions=[
        "回执已生成",
        "验证公钥可用",
        "验证算法已实现"
    ],
    
    steps=[
        "1. 测试有效回执验证通过",
        "2. 测试篡改回执验证失败",
        "3. 测试过期回执验证",
        "4. 测试规则版本不匹配检测",
        "5. 测试配置签名验证",
        "6. 测试批量验证",
        "7. 验证验证性能"
    ],
    
    expected_results=[
        "有效回执验证通过",
        "篡改回执验证失败",
        "过期回执可检测",
        "规则版本不匹配可检测",
        "配置签名验证正确",
        "批量验证性能>1000次/秒",
        "验证结果可信"
    ],
    
    test_data={
        "verification_tests": [
            {
                "test": "valid_receipt",
                "expected": "pass",
                "description": "Valid receipt should verify"
            },
            {
                "test": "tampered_receipt",
                "expected": "fail",
                "description": "Tampered receipt should fail"
            },
            {
                "test": "expired_receipt",
                "expected": "fail",
                "description": "Expired receipt should fail"
            },
            {
                "test": "wrong_rule_version",
                "expected": "fail",
                "description": "Wrong rule version should fail"
            }
        ]
    },
    
    success_criteria="回执签名可校验通过",
    related_defects=[],
    automated=False,
    automation_script="tests/unit/test_audit_verification.py::test_receipt_verification"
)


# Export all test cases
TEST_CASES = [TC_110, TC_111]
