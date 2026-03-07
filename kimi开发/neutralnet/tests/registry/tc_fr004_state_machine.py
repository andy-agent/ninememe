"""
TC-030 ~ TC-032: FR-004 Session State Machine Test Cases

功能需求: FR-004 会话状态机
覆盖范围: 合法状态流转、非法状态流转拒绝、事件重放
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
# TC-030: State Machine Valid Transitions
# =============================================================================

TC_030 = TestCase(
    id="TC-030",
    name="会话状态机 - 合法状态流转",
    fr_id="FR-004",
    priority="P0",
    test_type="unit",
    
    preconditions=[
        "状态机实现正确",
        "状态定义完整"
    ],
    
    steps=[
        "1. 测试 NEW -> DISCOVERED 流转",
        "2. 测试 DISCOVERED -> HANDSHAKE_PENDING 流转",
        "3. 测试 HANDSHAKE_PENDING -> ESTABLISHED 流转",
        "4. 测试 ESTABLISHED -> RUNNING 流转",
        "5. 测试 RUNNING -> SETTLING 流转",
        "6. 测试 SETTLING -> CLOSED 流转",
        "7. 测试任意状态 -> FAILED 流转",
        "8. 验证完整生命周期流转"
    ],
    
    expected_results=[
        "所有合法流转被接受",
        "状态变更事件被记录",
        "状态变更时间戳准确",
        "流转触发条件正确执行",
        "完整生命周期可正常完成"
    ],
    
    test_data={
        "valid_transitions": [
            {"from": "NEW", "to": "DISCOVERED", "event": "discover"},
            {"from": "DISCOVERED", "to": "HANDSHAKE_PENDING", "event": "handshake_init"},
            {"from": "HANDSHAKE_PENDING", "to": "ESTABLISHED", "event": "handshake_success"},
            {"from": "ESTABLISHED", "to": "RUNNING", "event": "first_invoke"},
            {"from": "RUNNING", "to": "SETTLING", "event": "close_initiated"},
            {"from": "SETTLING", "to": "CLOSED", "event": "settlement_complete"},
            {"from": "NEW", "to": "FAILED", "event": "error"},
            {"from": "DISCOVERED", "to": "FAILED", "event": "error"},
            {"from": "HANDSHAKE_PENDING", "to": "FAILED", "event": "handshake_fail"},
            {"from": "ESTABLISHED", "to": "FAILED", "event": "error"},
            {"from": "RUNNING", "to": "FAILED", "event": "error"},
            {"from": "SETTLING", "to": "FAILED", "event": "settlement_error"}
        ]
    },
    
    success_criteria="所有合法状态流转正确执行",
    related_defects=[],
    automated=False,
    automation_script="tests/unit/test_state_machine.py::test_valid_transitions"
)


# =============================================================================
# TC-031: State Machine Invalid Transitions
# =============================================================================

TC_031 = TestCase(
    id="TC-031",
    name="会话状态机 - 非法状态流转拒绝",
    fr_id="FR-004",
    priority="P0",
    test_type="unit",
    
    preconditions=[
        "状态机实现正确",
        "非法流转检测已启用"
    ],
    
    steps=[
        "1. 测试 NEW -> RUNNING 非法流转",
        "2. 测试 NEW -> CLOSED 非法流转",
        "3. 测试 CLOSED -> RUNNING 非法流转",
        "4. 测试 FAILED -> ESTABLISHED 非法流转",
        "5. 测试 RUNNING -> NEW 非法流转",
        "6. 测试 SETTLING -> RUNNING 非法流转",
        "7. 验证非法流转被拒绝率100%",
        "8. 验证非法流转被记录日志"
    ],
    
    expected_results=[
        "所有非法流转被拒绝",
        "拒绝率100%",
        "返回明确的错误信息",
        "非法尝试被记录审计日志",
        "会话状态保持不变",
        "系统稳定性不受影响"
    ],
    
    test_data={
        "invalid_transitions": [
            {"from": "NEW", "to": "RUNNING", "reason": "must handshake first"},
            {"from": "NEW", "to": "CLOSED", "reason": "must go through lifecycle"},
            {"from": "CLOSED", "to": "RUNNING", "reason": "closed is terminal"},
            {"from": "FAILED", "to": "ESTABLISHED", "reason": "failed is terminal"},
            {"from": "RUNNING", "to": "NEW", "reason": "cannot go back"},
            {"from": "SETTLING", "to": "RUNNING", "reason": "settling is finalizing"},
            {"from": "DISCOVERED", "to": "SETTLING", "reason": "must establish first"}
        ]
    },
    
    success_criteria="非法状态流转100%被拒绝",
    related_defects=[],
    automated=False,
    automation_script="tests/unit/test_state_machine.py::test_invalid_transitions"
)


# =============================================================================
# TC-032: State Machine Event Replay
# =============================================================================

TC_032 = TestCase(
    id="TC-032",
    name="会话状态机 - 事件重放恢复",
    fr_id="FR-004",
    priority="P0",
    test_type="integration",
    
    preconditions=[
        "事件存储正常",
        "状态机支持重放",
        "测试会话事件序列已记录"
    ],
    
    steps=[
        "1. 创建一个完整会话并记录所有事件",
        "2. 从事件日志中提取事件序列",
        "3. 重置会话状态为NEW",
        "4. 按顺序重放所有事件",
        "5. 验证最终状态与原始状态一致",
        "6. 测试部分重放(中间状态恢复)",
        "7. 测试乱序事件重放(应被拒绝)",
        "8. 验证重放性能"
    ],
    
    expected_results=[
        "完整重放恢复最终状态",
        "部分重放可从中间状态继续",
        "乱序事件重放被拒绝",
        "重放后状态与原始一致",
        "事件时间戳保持一致",
        "重放性能>1000事件/秒"
    ],
    
    test_data={
        "event_sequence": [
            {"event": "discover", "from": "NEW", "to": "DISCOVERED", "timestamp": "T1"},
            {"event": "handshake_init", "from": "DISCOVERED", "to": "HANDSHAKE_PENDING", "timestamp": "T2"},
            {"event": "handshake_success", "from": "HANDSHAKE_PENDING", "to": "ESTABLISHED", "timestamp": "T3"},
            {"event": "first_invoke", "from": "ESTABLISHED", "to": "RUNNING", "timestamp": "T4"},
            {"event": "invoke", "from": "RUNNING", "to": "RUNNING", "timestamp": "T5"},
            {"event": "close_initiated", "from": "RUNNING", "to": "SETTLING", "timestamp": "T6"},
            {"event": "settlement_complete", "from": "SETTLING", "to": "CLOSED", "timestamp": "T7"}
        ]
    },
    
    success_criteria="事件重放正确恢复会话状态",
    related_defects=[],
    automated=False,
    automation_script="tests/integration/test_session_lifecycle.py::test_event_replay"
)


# Export all test cases
TEST_CASES = [TC_030, TC_031, TC_032]
