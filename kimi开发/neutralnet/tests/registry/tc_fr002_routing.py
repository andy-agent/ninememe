"""
TC-010 ~ TC-012: FR-002 Explicit Tiered Routing Test Cases

功能需求: FR-002 显式分级路由
覆盖范围: 分级路由决策、回退机制、路由评分算法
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
# TC-010: Tiered Routing Primary Selection
# =============================================================================

TC_010 = TestCase(
    id="TC-010",
    name="分级路由 - Primary节点选择",
    fr_id="FR-002",
    priority="P0",
    test_type="unit",
    
    preconditions=[
        "路由评分算法已配置",
        "Registry中存在多个候选节点",
        "节点元数据包含完整的SLA和信誉信息"
    ],
    
    steps=[
        "1. 构造discover请求，needs_residential=true, needs_sha=true",
        "2. 调用路由评分函数计算各节点得分",
        "3. 验证返回primary节点为得分最高者",
        "4. 重复相同请求10次，验证输出稳定一致",
        "5. 测试不同tier组合(L0/L1/L2)的路由决策",
        "6. 验证路由决策符合显式tier指定"
    ],
    
    expected_results=[
        "路由评分计算正确(信誉40%+SLA30%+延迟20%+质押10%)",
        "相同输入输出稳定一致",
        "primary节点选择得分最高者",
        "L2请求路由到SHA节点",
        "L1请求路由到Exit节点",
        "L0请求路由到Relay节点"
    ],
    
    test_data={
        "routing_request_l2": {
            "needs_residential": True,
            "needs_sha": True,
            "target_region": "US",
            "model_family": "gpt",
            "latency_budget_ms": 800
        },
        "routing_request_l1": {
            "needs_residential": True,
            "needs_sha": False,
            "target_region": "US",
            "model_family": "gpt"
        },
        "routing_request_l0": {
            "needs_residential": False,
            "needs_sha": False,
            "target_region": "US"
        }
    },
    
    success_criteria="路由决策正确且稳定一致",
    related_defects=[],
    automated=False,
    automation_script="tests/unit/test_routing_score.py::test_primary_selection"
)


# =============================================================================
# TC-011: Tiered Routing Fallback
# =============================================================================

TC_011 = TestCase(
    id="TC-011",
    name="分级路由 - Fallback回退机制",
    fr_id="FR-002",
    priority="P0",
    test_type="integration",
    
    preconditions=[
        "primary节点已选定",
        "fallback节点列表已配置",
        "节点健康状态监控正常"
    ],
    
    steps=[
        "1. 创建会话并获取primary+fallback节点",
        "2. 模拟primary节点故障(返回5xx错误)",
        "3. 验证系统在1秒内切换到fallback节点",
        "4. 验证会话状态保持ESTABLISHED",
        "5. 验证调用继续正常执行",
        "6. 验证故障事件被记录",
        "7. 模拟fallback也故障，验证进入FAILED状态"
    ],
    
    expected_results=[
        "primary故障后1秒内切换到fallback",
        "切换过程对调用方透明",
        "会话状态正确维护",
        "fallback成功接管后调用正常",
        "所有fallback都故障时会话进入FAILED",
        "故障切换事件完整记录"
    ],
    
    test_data={
        "primary_node": "exit-us-001",
        "fallback_nodes": ["exit-us-002", "exit-us-003"],
        "failover_timeout_ms": 1000,
        "session_id": "test-session-001"
    },
    
    success_criteria="fallback机制在1秒内正确触发",
    related_defects=[],
    automated=False,
    automation_script="tests/integration/test_routing_fallback.py::test_failover_mechanism"
)


# =============================================================================
# TC-012: Routing Score Algorithm
# =============================================================================

TC_012 = TestCase(
    id="TC-012",
    name="路由评分算法 - 多维度评分计算",
    fr_id="FR-002",
    priority="P0",
    test_type="unit",
    
    preconditions=[
        "评分权重配置已加载",
        "测试节点数据准备完毕"
    ],
    
    steps=[
        "1. 测试信誉评分计算(40%权重)",
        "2. 测试SLA可用性评分计算(30%权重)",
        "3. 测试延迟逆向评分计算(20%权重)",
        "4. 测试质押比例评分计算(10%权重)",
        "5. 测试综合评分计算",
        "6. 测试边界条件(零值、最大值)",
        "7. 测试评分可配置性(修改权重)"
    ],
    
    expected_results=[
        "信誉评分 = reputation_score * 0.4",
        "SLA评分 = availability * 100 * 0.3",
        "延迟评分 = max(0, (1000 - latency) / 1000 * 100) * 0.2",
        "质押评分 = min(100, stake_nc / 1000) * 0.1",
        "综合评分 = 各项评分之和",
        "边界条件处理正确",
        "权重配置可动态调整"
    ],
    
    test_data={
        "test_nodes": [
            {"reputation": 95, "availability": 0.999, "latency_ms": 100, "stake_nc": 50000},
            {"reputation": 80, "availability": 0.990, "latency_ms": 200, "stake_nc": 30000},
            {"reputation": 60, "availability": 0.950, "latency_ms": 500, "stake_nc": 10000}
        ],
        "weights": {
            "reputation": 0.4,
            "availability": 0.3,
            "latency": 0.2,
            "stake": 0.1
        }
    },
    
    success_criteria="评分算法计算准确，边界处理正确",
    related_defects=[],
    automated=False,
    automation_script="tests/unit/test_routing_score.py::test_score_calculation"
)


# Export all test cases
TEST_CASES = [TC_010, TC_011, TC_012]
