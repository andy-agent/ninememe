"""
TC-140: FR-015 Admin Panel Strategy Audit Test Case

功能需求: FR-015 管理后台能力
覆盖范围: 策略配置、审计日志、变更追溯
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
# TC-140: Admin Strategy Audit
# =============================================================================

TC_140 = TestCase(
    id="TC-140",
    name="管理后台 - 策略变更审计",
    fr_id="FR-015",
    priority="P2",
    test_type="e2e",
    
    preconditions=[
        "管理后台已部署",
        "管理员账号已配置",
        "审计日志系统已启用"
    ],
    
    steps=[
        "1. 管理员登录后台",
        "2. 修改熔断阈值配置",
        "3. 验证变更被记录审计日志",
        "4. 验证日志包含操作者、时间戳、变更内容",
        "5. 修改路由权重配置",
        "6. 验证配置变更可追溯",
        "7. 测试配置回滚功能",
        "8. 验证历史版本可查询"
    ],
    
    expected_results=[
        "管理员操作可登录",
        "配置变更被记录",
        "审计日志包含操作者",
        "审计日志包含时间戳",
        "审计日志包含变更内容",
        "变更历史可查询",
        "配置可回滚",
        "所有策略变更有审计"
    ],
    
    test_data={
        "config_types": [
            "circuit_breaker_threshold",
            "routing_weights",
            "sla_thresholds",
            "penalty_rules",
            "settlement_rules"
        ],
        "audit_fields": [
            "operator_id",
            "operation_type",
            "timestamp",
            "old_value",
            "new_value",
            "reason",
            "ip_address"
        ],
        "retention_policy": {
            "audit_logs_days": 365,
            "config_history_versions": 100
        }
    },
    
    success_criteria="所有策略变更有操作者与时间戳",
    related_defects=[],
    automated=False,
    automation_script="tests/e2e/test_admin_audit.py::test_strategy_audit"
)


# Export all test cases
TEST_CASES = [TC_140]
