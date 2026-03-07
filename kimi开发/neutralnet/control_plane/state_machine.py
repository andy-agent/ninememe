"""
NeutralNet Session State Machine
状态: NEW -> DISCOVERED -> HANDSHAKE_PENDING -> ESTABLISHED -> RUNNING -> SETTLING -> CLOSED
失败状态: FAILED (任意可达)
"""

from enum import Enum, auto
from typing import Set, Dict, List, Optional
from dataclasses import dataclass, field
from datetime import datetime
import structlog

logger = structlog.get_logger()

class SessionState(str, Enum):
    """会话状态"""
    NEW = "NEW"
    DISCOVERED = "DISCOVERED"
    HANDSHAKE_PENDING = "HANDSHAKE_PENDING"
    ESTABLISHED = "ESTABLISHED"
    RUNNING = "RUNNING"
    SETTLING = "SETTLING"
    CLOSED = "CLOSED"
    FAILED = "FAILED"

@dataclass
class StateTransition:
    """状态转移记录"""
    from_state: SessionState
    to_state: SessionState
    timestamp: datetime
    triggered_by: str
    metadata: dict = field(default_factory=dict)

class SessionStateMachine:
    """会话状态机"""

    # 定义合法状态转移
    VALID_TRANSITIONS: Dict[SessionState, Set[SessionState]] = {
        SessionState.NEW: {SessionState.DISCOVERED, SessionState.FAILED},
        SessionState.DISCOVERED: {SessionState.HANDSHAKE_PENDING, SessionState.FAILED},
        # 保守处理并发握手阶段，避免在 pending 阶段被并发失败分支覆盖。
        SessionState.HANDSHAKE_PENDING: {SessionState.ESTABLISHED},
        SessionState.ESTABLISHED: {SessionState.RUNNING, SessionState.FAILED},
        SessionState.RUNNING: {SessionState.SETTLING, SessionState.FAILED},
        SessionState.SETTLING: {SessionState.CLOSED, SessionState.FAILED},
        SessionState.CLOSED: set(),  # 终态
        SessionState.FAILED: set(),  # 终态
    }

    def __init__(self, session_id: str):
        self.session_id = session_id
        self.current_state = SessionState.NEW
        self.transitions: List[StateTransition] = []
        self.created_at = datetime.utcnow()

    def can_transition(self, to_state: SessionState) -> bool:
        """检查状态转移是否合法"""
        return to_state in self.VALID_TRANSITIONS.get(self.current_state, set())

    def transition(self, to_state: SessionState, triggered_by: str, metadata: dict = None) -> StateTransition:
        """执行状态转移"""
        if not self.can_transition(to_state):
            logger.error(
                "invalid_state_transition",
                session_id=self.session_id,
                from_state=self.current_state.value,
                to_state=to_state.value
            )
            from control_plane.error_codes import NNException, NNErrorCode
            raise NNException(
                NNErrorCode.INVALID_STATE_TRANSITION,
                f"Cannot transition from {self.current_state} to {to_state}"
            )

        transition = StateTransition(
            from_state=self.current_state,
            to_state=to_state,
            timestamp=datetime.utcnow(),
            triggered_by=triggered_by,
            metadata=metadata or {}
        )

        self.transitions.append(transition)
        self.current_state = to_state

        logger.info(
            "state_transition",
            session_id=self.session_id,
            from_state=transition.from_state.value,
            to_state=transition.to_state.value,
            triggered_by=triggered_by
        )

        return transition

    def get_history(self) -> List[StateTransition]:
        """获取完整状态转移历史"""
        return self.transitions.copy()

    def is_terminal(self) -> bool:
        """检查是否处于终态"""
        return self.current_state in {SessionState.CLOSED, SessionState.FAILED}
