"""
TC-001 ~ TC-003: FR-001 Node Registration and Discovery Test Cases

功能需求: FR-001 节点注册与发现
覆盖范围: 节点注册、心跳维护、能力标签检索
"""

from dataclasses import dataclass
from typing import List, Optional


@dataclass
class TestCase:
    """Test case definition structure."""
    id: str
    name: str
    fr_id: str
    priority: str  # P0, P1, P2
    test_type: str  # unit, integration, e2e
    
    # Test steps
    preconditions: List[str]
    steps: List[str]
    expected_results: List[str]
    
    # Test data
    test_data: dict
    
    # Success criteria
    success_criteria: str
    
    # Defect tracking
    related_defects: List[str]
    
    # Automation status
    automated: bool
    automation_script: Optional[str]


# =============================================================================
# TC-001: Node Registration
# =============================================================================

TC_001 = TestCase(
    id="TC-001",
    name="节点注册 - Relay/Exit/SHA节点成功注册",
    fr_id="FR-001",
    priority="P0",
    test_type="integration",
    
    preconditions=[
        "Registry服务正常运行",
        "节点具备有效的身份凭证",
        "节点元数据符合规范格式"
    ],
    
    steps=[
        "1. 构造节点注册请求，包含type/tier/region/model_family/pricing/sla/reputation/stake",
        "2. 发送POST /v1/registry/register请求",
        "3. 验证注册响应包含node_id和timestamp",
        "4. 等待3秒后发送discover查询",
        "5. 验证节点出现在discover结果中"
    ],
    
    expected_results=[
        "注册响应HTTP 200，包含有效node_id",
        "节点元数据完整保存",
        "3秒内discover可见该节点",
        "节点状态初始化为healthy"
    ],
    
    test_data={
        "relay_node": {
            "type": "relay",
            "tier": "L0",
            "region": "US",
            "pricing": {"seat_fee_nc": 0, "per_call_nc": 1, "per_token_nc": 0},
            "sla": {"availability": 0.999, "p95_latency_ms": 50},
            "stake_nc": 10000
        },
        "exit_node": {
            "type": "exit",
            "tier": "L1",
            "region": "US",
            "model_family": "gpt",
            "pricing": {"seat_fee_nc": 10, "per_call_nc": 5, "per_token_nc": 0.001},
            "sla": {"availability": 0.995, "p95_latency_ms": 150},
            "stake_nc": 50000
        },
        "sha_node": {
            "type": "sha_api",
            "tier": "L2",
            "region": "US",
            "model_family": "gpt",
            "pricing": {"seat_fee_nc": 50, "per_call_nc": 10, "per_token_nc": 0.002},
            "sla": {"availability": 0.999, "p95_latency_ms": 200},
            "stake_nc": 100000
        }
    },
    
    success_criteria="所有类型节点注册成功，3秒内可发现",
    related_defects=[],
    automated=False,
    automation_script="tests/integration/test_node_registration.py::test_node_register_success"
)


# =============================================================================
# TC-002: Node Heartbeat
# =============================================================================

TC_002 = TestCase(
    id="TC-002",
    name="节点心跳 - 健康状态维护与失联检测",
    fr_id="FR-001",
    priority="P0",
    test_type="integration",
    
    preconditions=[
        "节点已完成注册",
        "心跳阈值配置为30秒",
        "失联阈值配置为90秒"
    ],
    
    steps=[
        "1. 注册测试节点",
        "2. 每20秒发送心跳，验证状态保持healthy",
        "3. 停止发送心跳，等待90秒",
        "4. 查询节点状态，验证标记为degraded",
        "5. 再等待90秒，验证标记为down",
        "6. 恢复心跳，验证状态恢复为healthy"
    ],
    
    expected_results=[
        "正常心跳保持节点healthy状态",
        "失联90秒后标记为degraded",
        "失联180秒后标记为down",
        "恢复心跳后状态恢复healthy",
        "状态变更事件被记录"
    ],
    
    test_data={
        "heartbeat_interval_sec": 20,
        "degraded_threshold_sec": 90,
        "down_threshold_sec": 180,
        "node_id": "test-node-001"
    },
    
    success_criteria="心跳机制正确维护节点健康状态",
    related_defects=[],
    automated=False,
    automation_script="tests/integration/test_node_registration.py::test_node_heartbeat"
)


# =============================================================================
# TC-003: Node Discovery
# =============================================================================

TC_003 = TestCase(
    id="TC-003",
    name="节点发现 - 基于能力标签的检索",
    fr_id="FR-001",
    priority="P0",
    test_type="integration",
    
    preconditions=[
        "Registry中存在多种类型节点",
        "节点具有不同的region/model_family/tier标签"
    ],
    
    steps=[
        "1. 注册10个不同region的节点(US/EU/APAC/CN)",
        "2. 注册5个不同model_family的节点(gpt/claude/gemini)",
        "3. 注册3个不同tier的节点(L0/L1/L2)",
        "4. 发送discover请求，按region=US过滤",
        "5. 发送discover请求，按model_family=gpt过滤",
        "6. 发送discover请求，按tier=L2过滤",
        "7. 发送discover请求，组合多个过滤条件",
        "8. 验证返回结果符合过滤条件"
    ],
    
    expected_results=[
        "按region过滤返回对应region节点",
        "按model_family过滤返回支持该模型的节点",
        "按tier过滤返回对应tier节点",
        "组合过滤返回满足所有条件的节点",
        "返回节点包含完整的元数据",
        "响应时间<100ms"
    ],
    
    test_data={
        "filter_by_region": {"region": "US"},
        "filter_by_model": {"model_family": "gpt"},
        "filter_by_tier": {"tier": "L2"},
        "combined_filter": {"region": "US", "tier": "L2", "model_family": "gpt"}
    },
    
    success_criteria="发现功能正确支持各种过滤条件",
    related_defects=[],
    automated=False,
    automation_script="tests/integration/test_node_registration.py::test_node_discovery"
)


# Export all test cases
TEST_CASES = [TC_001, TC_002, TC_003]
