"""
TC-120 ~ TC-121: FR-013 Monitoring and Alerting Test Cases

功能需求: FR-013 运维看板与告警
覆盖范围: 指标采集、告警链路、看板展示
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
# TC-120: Monitoring Metrics Collection
# =============================================================================

TC_120 = TestCase(
    id="TC-120",
    name="监控 - 指标采集链路",
    fr_id="FR-013",
    priority="P1",
    test_type="integration",
    
    preconditions=[
        "Telemetry服务正常运行",
        "指标采集器已配置",
        "存储后端可用"
    ],
    
    steps=[
        "1. 验证metrics采集(成功率、延迟、QPS)",
        "2. 验证logs采集(错误日志、审计日志)",
        "3. 验证traces采集(分布式追踪)",
        "4. 测试核心链路追踪覆盖率",
        "5. 验证指标标签完整性",
        "6. 测试采集性能开销",
        "7. 验证数据完整性(无丢失)"
    ],
    
    expected_results=[
        "metrics采集完整",
        "logs采集完整",
        "traces采集完整",
        "核心链路追踪覆盖率>95%",
        "指标标签完整",
        "采集开销<5%",
        "数据无丢失"
    ],
    
    test_data={
        "metrics_categories": [
            "request_rate", "error_rate", "latency_p50", "latency_p95", "latency_p99",
            "active_sessions", "ledger_entries_rate", "settlement_amount"
        ],
        "log_types": ["access", "error", "audit", "security"],
        "trace_coverage_targets": {
            "discover": 0.99,
            "handshake": 0.99,
            "invoke": 0.99,
            "settle": 0.95
        }
    },
    
    success_criteria="关键链路追踪覆盖率>95%",
    related_defects=[],
    automated=False,
    automation_script="tests/integration/test_monitoring.py::test_metrics_collection"
)


# =============================================================================
# TC-121: Alerting Chain Validation
# =============================================================================

TC_121 = TestCase(
    id="TC-121",
    name="监控 - 告警链路验证",
    fr_id="FR-013",
    priority="P1",
    test_type="integration",
    
    preconditions=[
        "告警规则已配置",
        "告警通道已配置(邮件/短信/钉钉)",
        "告警升级策略已定义"
    ],
    
    steps=[
        "1. 模拟P0告警触发条件",
        "2. 验证P0告警触达时间<1分钟",
        "3. 测试P1告警触发",
        "4. 测试P2告警触发",
        "5. 测试告警升级(无人响应)",
        "6. 测试告警收敛(避免轰炸)",
        "7. 测试告警恢复通知",
        "8. 验证告警历史可查询"
    ],
    
    expected_results=[
        "P0告警平均触达时间<1分钟",
        "P1告警触达时间<5分钟",
        "P2告警触达时间<30分钟",
        "告警升级正确执行",
        "告警收敛生效",
        "恢复通知正确发送",
        "告警历史完整可查询"
    ],
    
    test_data={
        "alert_levels": {
            "P0": {"response_time_sla": 60, "channels": ["phone", "sms", "email"]},
            "P1": {"response_time_sla": 300, "channels": ["sms", "email"]},
            "P2": {"response_time_sla": 1800, "channels": ["email"]}
        },
        "alert_rules": [
            {"name": "high_error_rate", "condition": "error_rate > 5%", "level": "P0"},
            {"name": "ledger_inconsistency", "condition": "consistency_check_fail", "level": "P0"},
            {"name": "high_latency", "condition": "latency_p95 > 500ms", "level": "P1"}
        ],
        "escalation_policy": {
            "enabled": True,
            "escalation_interval_minutes": 15,
            "max_escalations": 3
        }
    },
    
    success_criteria="P0告警平均触达时间<1分钟",
    related_defects=[],
    automated=False,
    automation_script="tests/integration/test_alerting.py::test_alerting_chain"
)


# Export all test cases
TEST_CASES = [TC_120, TC_121]
