"""
TC-090 ~ TC-091: FR-010 Appeal Ticket System Test Cases

功能需求: FR-010 申诉工单系统
覆盖范围: 工单创建、生命周期管理、超时处理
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
# TC-090: Appeal Ticket Creation
# =============================================================================

TC_090 = TestCase(
    id="TC-090",
    name="申诉工单 - 创建与提交",
    fr_id="FR-010",
    priority="P1",
    test_type="integration",
    
    preconditions=[
        "申诉系统正常运行",
        "用户有申诉资格(未被永久封禁)",
        "申诉类型已定义"
    ],
    
    steps=[
        "1. 构造申诉请求，包含session_id和申诉原因",
        "2. 提交申诉证据(日志、截图等)",
        "3. 发送POST /v1/appeals请求",
        "4. 验证申诉创建成功",
        "5. 验证申诉状态为open",
        "6. 验证SLA截止时间计算正确",
        "7. 验证申诉通知发送给相关方",
        "8. 测试重复申诉被拒绝"
    ],
    
    expected_results=[
        "申诉创建成功",
        "返回有效appeal_id",
        "状态初始化为open",
        "SLA截止时间正确(7天)",
        "通知发送成功",
        "重复申诉被拒绝",
        "申诉与session关联正确"
    ],
    
    test_data={
        "appeal_types": ["sla_violation", "wrongful_ban", "billing_dispute", "service_quality"],
        "sla_config": {
            "response_time_hours": 72,
            "resolution_time_hours": 168
        },
        "valid_appeal": {
            "session_id": "session-001",
            "type": "sla_violation",
            "description": "Latency exceeded SLA threshold",
            "evidence": ["latency_metrics", "error_logs"]
        }
    },
    
    success_criteria="工单状态完整可追踪",
    related_defects=[],
    automated=False,
    automation_script="tests/integration/test_appeal.py::test_ticket_creation"
)


# =============================================================================
# TC-091: Appeal Ticket Resolution
# =============================================================================

TC_091 = TestCase(
    id="TC-091",
    name="申诉工单 - 处理与解决",
    fr_id="FR-010",
    priority="P1",
    test_type="integration",
    
    preconditions=[
        "申诉工单已创建",
        "审核人员已分配",
        "申诉处理流程已定义"
    ],
    
    steps=[
        "1. 审核人员查看申诉详情",
        "2. 审核人员提交审核意见",
        "3. 测试approve决议流程",
        "4. 测试reject决议流程",
        "5. 验证决议后信誉更新",
        "6. 验证决议后奖惩执行",
        "7. 测试SLA超时自动处理",
        "8. 验证申诉全链路可追溯"
    ],
    
    expected_results=[
        "申诉详情可查看",
        "审核意见可提交",
        "approve决议执行正确",
        "reject决议执行正确",
        "信誉分正确更新",
        "奖惩正确执行",
        "SLA超时自动处理",
        "全链路可追溯"
    ],
    
    test_data={
        "resolution_workflow": {
            "states": ["open", "under_review", "resolved", "closed"],
            "resolutions": ["approved", "rejected", "partially_approved"]
        },
        "reputation_impact": {
            "approved": {"appellant": +5, "respondent": -10},
            "rejected": {"appellant": -2, "respondent": 0}
        },
        "penalty_rules": {
            "sla_violation_confirmed": "stake_penalty_5%",
            "wrongful_ban_confirmed": "compensation_100_nc"
        },
        "timeout_handling": {
            "response_timeout_action": "escalate",
            "resolution_timeout_action": "auto_approve"
        }
    },
    
    success_criteria="超时触发惩罚逻辑正确",
    related_defects=[],
    automated=False,
    automation_script="tests/integration/test_appeal.py::test_ticket_resolution"
)


# Export all test cases
TEST_CASES = [TC_090, TC_091]
