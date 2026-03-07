"""
TC-040 ~ TC-042: FR-005 SHA Account Pool Switching Test Cases

功能需求: FR-005 SHA账号池与自动切换
覆盖范围: active/standby账号池、自动failover、健康检查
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
# TC-040: Account Pool Active Switch
# =============================================================================

TC_040 = TestCase(
    id="TC-040",
    name="SHA账号池 - Active账号异常切换",
    fr_id="FR-005",
    priority="P0",
    test_type="integration",
    
    preconditions=[
        "SHA Runtime正常运行",
        "账号池配置完成(active + standby)",
        "健康检查机制已启用"
    ],
    
    steps=[
        "1. 验证初始状态：active账号正常工作",
        "2. 模拟active账号异常(返回401/403/429)",
        "3. 验证健康检查检测到异常",
        "4. 验证自动切换到standby账号",
        "5. 验证切换时间<=2秒",
        "6. 验证会话继续正常执行",
        "7. 验证切换事件被记录",
        "8. 验证原active账号被标记为unhealthy"
    ],
    
    expected_results=[
        "active异常被健康检查检测",
        "自动切换到standby账号",
        "切换时间<=2秒",
        "切换成功率>99%",
        "会话无感知继续",
        "切换事件完整记录",
        "账号状态正确更新"
    ],
    
    test_data={
        "account_pool": {
            "active": "openai-key-active-001",
            "standby": ["openai-key-standby-001", "openai-key-standby-002"],
            "health_check_interval_sec": 30
        },
        "error_scenarios": [
            {"error_code": 401, "description": "invalid_api_key"},
            {"error_code": 403, "description": "permission_denied"},
            {"error_code": 429, "description": "rate_limit_exceeded"},
            {"error_code": 500, "description": "provider_error"}
        ]
    },
    
    success_criteria="账号切换成功率>99%，切换时间<=2秒",
    related_defects=[],
    automated=False,
    automation_script="tests/integration/test_sha_failover.py::test_account_switch"
)


# =============================================================================
# TC-041: Account Pool Failover
# =============================================================================

TC_041 = TestCase(
    id="TC-041",
    name="SHA账号池 - 多级Failover",
    fr_id="FR-005",
    priority="P0",
    test_type="integration",
    
    preconditions=[
        "账号池包含多个standby账号",
        "failover策略已配置",
        "所有账号初始状态healthy"
    ],
    
    steps=[
        "1. 模拟第一个standby切换后active也异常",
        "2. 验证自动切换到第二个standby",
        "3. 验证所有standby都异常时进入降级模式",
        "4. 测试账号恢复后自动回到active",
        "5. 验证failover顺序按优先级执行",
        "6. 测试快速连续failover场景",
        "7. 验证failover次数限制"
    ],
    
    expected_results=[
        "多级failover正确执行",
        "failover顺序符合优先级",
        "所有账号异常时进入降级模式",
        "账号恢复后可自动回切",
        "快速failover有保护机制",
        "failover次数有限制"
    ],
    
    test_data={
        "failover_chain": [
            {"priority": 1, "account": "key-001", "status": "active"},
            {"priority": 2, "account": "key-002", "status": "standby"},
            {"priority": 3, "account": "key-003", "status": "standby"}
        ],
        "failover_config": {
            "max_failovers_per_minute": 5,
            "cooldown_period_sec": 60,
            "auto_recovery_check_interval_sec": 300
        }
    },
    
    success_criteria="多级failover机制正确工作",
    related_defects=[],
    automated=False,
    automation_script="tests/integration/test_sha_failover.py::test_multi_level_failover"
)


# =============================================================================
# TC-042: Account Pool Health Check
# =============================================================================

TC_042 = TestCase(
    id="TC-042",
    name="SHA账号池 - 健康检查机制",
    fr_id="FR-005",
    priority="P0",
    test_type="unit",
    
    preconditions=[
        "健康检查算法实现正确",
        "测试账号可用"
    ],
    
    steps=[
        "1. 测试正常账号健康检查通过",
        "2. 测试异常账号健康检查失败",
        "3. 测试健康检查间隔配置",
        "4. 测试连续失败阈值触发",
        "5. 测试健康恢复检测",
        "6. 测试健康状态持久化",
        "7. 验证健康检查性能开销"
    ],
    
    expected_results=[
        "正常账号检查返回healthy",
        "异常账号检查返回unhealthy",
        "检查间隔符合配置",
        "连续失败达到阈值才标记异常",
        "恢复后检测及时",
        "状态持久化正确",
        "性能开销<1%"
    ],
    
    test_data={
        "health_check_config": {
            "interval_sec": 30,
            "timeout_sec": 5,
            "consecutive_failures_threshold": 3,
            "recovery_check_interval_sec": 60
        },
        "test_accounts": [
            {"id": "healthy-account", "expected_status": "healthy"},
            {"id": "unhealthy-account", "expected_status": "unhealthy", "error": "rate_limited"},
            {"id": "degraded-account", "expected_status": "degraded", "latency_ms": 5000}
        ]
    },
    
    success_criteria="健康检查准确检测账号状态",
    related_defects=[],
    automated=False,
    automation_script="tests/unit/test_sha_health_check.py::test_health_check_mechanism"
)


# Export all test cases
TEST_CASES = [TC_040, TC_041, TC_042]
