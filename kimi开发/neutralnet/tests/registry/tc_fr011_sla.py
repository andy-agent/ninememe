"""
TC-100 ~ TC-101: FR-011 SLA Calculation and Penalty Test Cases

功能需求: FR-011 SLA计算与惩罚
覆盖范围: SLA指标计算、惩罚触发、周报生成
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
# TC-100: SLA Metric Calculation
# =============================================================================

TC_100 = TestCase(
    id="TC-100",
    name="SLA - 指标计算",
    fr_id="FR-011",
    priority="P1",
    test_type="unit",
    
    preconditions=[
        "SLA指标定义已确定",
        "指标采集数据已准备",
        "计算公式已实现"
    ],
    
    steps=[
        "1. 测试可用性(availability)计算",
        "2. 测试延迟P95(latency_p95)计算",
        "3. 测试申诉成功率(appeal_success_rate)计算",
        "4. 测试恢复时间(recovery_time)计算",
        "5. 测试争议率(dispute_rate)计算",
        "6. 验证日度计算结果",
        "7. 验证周度聚合结果",
        "8. 测试边界条件(零值、空值)"
    ],
    
    expected_results=[
        "可用性 = (总请求-失败请求)/总请求",
        "延迟P95计算正确",
        "申诉成功率 = 成功申诉/总申诉",
        "恢复时间计算正确",
        "争议率计算正确",
        "日度计算准确",
        "周度聚合正确",
        "边界条件处理正确"
    ],
    
    test_data={
        "sla_metrics": {
            "availability": {"formula": "(total - failed) / total", "threshold": 0.995},
            "latency_p95": {"unit": "ms", "threshold": 200},
            "appeal_success_rate": {"threshold": 0.95},
            "recovery_time": {"unit": "sec", "threshold": 600},
            "dispute_rate": {"threshold": 0.01}
        },
        "test_data_sample": {
            "total_sessions": 10000,
            "failed_sessions": 20,
            "latency_samples_ms": [100, 150, 200, 250, 300] * 2000,
            "total_appeals": 10,
            "successful_appeals": 9,
            "disputes": 30
        }
    },
    
    success_criteria="SLA指标日度计算准确",
    related_defects=[],
    automated=False,
    automation_script="tests/unit/test_sla_calculation.py::test_metric_calculation"
)


# =============================================================================
# TC-101: SLA Penalty Execution
# =============================================================================

TC_101 = TestCase(
    id="TC-101",
    name="SLA - 惩罚自动执行",
    fr_id="FR-011",
    priority="P1",
    test_type="integration",
    
    preconditions=[
        "SLA阈值已配置",
        "惩罚规则已定义",
        "惩罚执行机制已启用"
    ],
    
    steps=[
        "1. 模拟SLA指标低于阈值",
        "2. 验证惩罚触发",
        "3. 测试tier降级惩罚",
        "4. 测试信誉扣分惩罚",
        "5. 测试质押罚没惩罚",
        "6. 测试限流惩罚",
        "7. 验证惩罚事件被记录",
        "8. 验证惩罚通知发送"
    ],
    
    expected_results=[
        "SLA低于阈值时惩罚自动触发",
        "tier降级正确执行",
        "信誉扣分正确计算",
        "质押罚没正确执行",
        "限流正确配置",
        "惩罚事件完整记录",
        "惩罚通知正确发送",
        "惩罚执行率100%"
    ],
    
    test_data={
        "penalty_rules": {
            "availability_violation": {
                "threshold": 0.995,
                "penalties": ["tier_downgrade", "reputation_penalty_10"]
            },
            "latency_violation": {
                "threshold_ms": 200,
                "penalties": ["reputation_penalty_5"]
            },
            "appeal_failure": {
                "threshold": 0.95,
                "penalties": ["stake_penalty_5_percent"]
            },
            "severe_violation": {
                "conditions": ["multiple_violations"],
                "penalties": ["rate_limit", "temporary_ban"]
            }
        },
        "test_scenarios": [
            {"host_id": "H1", "availability": 0.99, "expected_penalty": "tier_downgrade"},
            {"host_id": "H2", "latency_p95": 300, "expected_penalty": "reputation_penalty_5"}
        ]
    },
    
    success_criteria="违约动作自动执行率100%",
    related_defects=[],
    automated=False,
    automation_script="tests/integration/test_sla_penalty.py::test_penalty_execution"
)


# Export all test cases
TEST_CASES = [TC_100, TC_101]
