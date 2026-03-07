"""
NeutralNet Session State Machine V2
会话状态机V2: 完整状态转移、非法转移拒绝、事件日志、可重放历史

状态图:
    NEW -> DISCOVERED -> HANDSHAKE_PENDING -> ESTABLISHED -> RUNNING -> SETTLING -> CLOSED
    
    失败转移 (任意状态可达):
    * -> FAILED
    
    恢复转移:
    FAILED -> NEW (重新初始化)
    
    特殊转移:
    RUNNING -> PAUSED (暂停)
    PAUSED -> RUNNING (恢复)
    ESTABLISHED -> SUSPENDED (挂起)
    SUSPENDED -> ESTABLISHED (恢复)
"""

from enum import Enum, auto
from typing import Set, Dict, List, Optional, Callable, Any, Tuple
from dataclasses import dataclass, field
from datetime import datetime
from collections import deque
import json
import structlog

from control_plane.error_codes import NNException, NNErrorCode

logger = structlog.get_logger()


class SessionState(str, Enum):
    """会话状态"""
    NEW = "NEW"                           # 新建
    DISCOVERED = "DISCOVERED"             # 已发现端点
    HANDSHAKE_PENDING = "HANDSHAKE_PENDING"  # 握手进行中
    ESTABLISHED = "ESTABLISHED"           # 已建立
    RUNNING = "RUNNING"                   # 运行中
    PAUSED = "PAUSED"                     # 已暂停
    SUSPENDED = "SUSPENDED"               # 已挂起
    SETTLING = "SETTLING"                 # 结算中
    CLOSED = "CLOSED"                     # 已关闭
    FAILED = "FAILED"                     # 已失败


class TransitionType(str, Enum):
    """转移类型"""
    NORMAL = "normal"           # 正常转移
    FAILURE = "failure"         # 失败转移
    RECOVERY = "recovery"       # 恢复转移
    ADMIN = "admin"             # 管理操作
    TIMEOUT = "timeout"         # 超时


@dataclass
class StateEvent:
    """状态事件"""
    event_id: str
    timestamp: datetime
    from_state: SessionState
    to_state: SessionState
    transition_type: TransitionType
    triggered_by: str
    metadata: Dict[str, Any] = field(default_factory=dict)
    validation_result: bool = True
    error_message: Optional[str] = None
    
    def to_dict(self) -> Dict[str, Any]:
        return {
            "event_id": self.event_id,
            "timestamp": self.timestamp.isoformat(),
            "from_state": self.from_state.value,
            "to_state": self.to_state.value,
            "transition_type": self.transition_type.value,
            "triggered_by": self.triggered_by,
            "metadata": self.metadata,
            "validation_result": self.validation_result,
            "error_message": self.error_message,
        }
    
    @classmethod
    def from_dict(cls, data: Dict[str, Any]) -> "StateEvent":
        return cls(
            event_id=data["event_id"],
            timestamp=datetime.fromisoformat(data["timestamp"]),
            from_state=SessionState(data["from_state"]),
            to_state=SessionState(data["to_state"]),
            transition_type=TransitionType(data["transition_type"]),
            triggered_by=data["triggered_by"],
            metadata=data.get("metadata", {}),
            validation_result=data.get("validation_result", True),
            error_message=data.get("error_message"),
        )


@dataclass
class StateTransition:
    """状态转移定义"""
    from_state: SessionState
    to_state: SessionState
    transition_type: TransitionType
    validator: Optional[Callable[["SessionStateMachine", Dict[str, Any]], bool]] = None
    pre_action: Optional[Callable[["SessionStateMachine", Dict[str, Any]], None]] = None
    post_action: Optional[Callable[["SessionStateMachine", Dict[str, Any]], None]] = None
    description: str = ""


class SessionStateMachine:
    """
    会话状态机V2
    
    特性:
    - 完整状态转移路径
    - 非法转移拒绝
    - 状态事件日志
    - 可重放的状态历史
    - 转移验证钩子
    - 转移前后动作
    """
    
    # 状态转移定义
    TRANSITIONS: Dict[Tuple[SessionState, SessionState], StateTransition] = {}
    
    # 有效转移映射 (用于快速查找)
    VALID_TRANSITIONS: Dict[SessionState, Set[SessionState]] = {}
    
    def __init__(self, session_id: str, metadata: Dict[str, Any] = None):
        self.session_id = session_id
        self.current_state = SessionState.NEW
        self.created_at = datetime.utcnow()
        self.updated_at = self.created_at
        
        # 事件历史
        self._events: List[StateEvent] = []
        self._event_counter = 0
        
        # 元数据
        self.metadata = metadata or {}
        
        # 状态进入/退出钩子
        self._state_enter_hooks: Dict[SessionState, List[Callable]] = {}
        self._state_exit_hooks: Dict[SessionState, List[Callable]] = {}
        
        # 转移监听器
        self._transition_listeners: List[Callable] = []
        
        # 初始化转移定义
        self._init_transitions()
        
        # 记录初始状态
        self._record_event(
            SessionState.NEW,
            SessionState.NEW,
            TransitionType.NORMAL,
            "initialization",
            {"message": "Session state machine initialized"},
        )
        
        logger.info(
            "state_machine_initialized",
            session_id=session_id,
            initial_state=self.current_state.value,
        )
    
    def _init_transitions(self):
        """初始化状态转移定义"""
        if self.TRANSITIONS:
            return  # 已初始化
            
        # 正常流程转移
        normal_transitions = [
            (SessionState.NEW, SessionState.DISCOVERED, "Endpoint discovered"),
            (SessionState.DISCOVERED, SessionState.HANDSHAKE_PENDING, "Handshake initiated"),
            (SessionState.HANDSHAKE_PENDING, SessionState.ESTABLISHED, "Handshake completed"),
            (SessionState.ESTABLISHED, SessionState.RUNNING, "First invocation"),
            (SessionState.RUNNING, SessionState.SETTLING, "Session closing"),
            (SessionState.SETTLING, SessionState.CLOSED, "Settlement complete"),
        ]
        
        for from_state, to_state, desc in normal_transitions:
            self.TRANSITIONS[(from_state, to_state)] = StateTransition(
                from_state=from_state,
                to_state=to_state,
                transition_type=TransitionType.NORMAL,
                description=desc,
            )
        
        # 失败转移 (任意状态到FAILED)
        for state in SessionState:
            if state != SessionState.FAILED and state != SessionState.CLOSED:
                self.TRANSITIONS[(state, SessionState.FAILED)] = StateTransition(
                    from_state=state,
                    to_state=SessionState.FAILED,
                    transition_type=TransitionType.FAILURE,
                    description=f"Failure from {state.value}",
                )
        
        # 恢复转移
        self.TRANSITIONS[(SessionState.FAILED, SessionState.NEW)] = StateTransition(
            from_state=SessionState.FAILED,
            to_state=SessionState.NEW,
            transition_type=TransitionType.RECOVERY,
            description="Recover from failure",
        )
        
        # 暂停/恢复转移
        self.TRANSITIONS[(SessionState.RUNNING, SessionState.PAUSED)] = StateTransition(
            from_state=SessionState.RUNNING,
            to_state=SessionState.PAUSED,
            transition_type=TransitionType.ADMIN,
            description="Pause session",
        )
        self.TRANSITIONS[(SessionState.PAUSED, SessionState.RUNNING)] = StateTransition(
            from_state=SessionState.PAUSED,
            to_state=SessionState.RUNNING,
            transition_type=TransitionType.ADMIN,
            description="Resume session",
        )
        
        # 挂起/恢复转移
        self.TRANSITIONS[(SessionState.ESTABLISHED, SessionState.SUSPENDED)] = StateTransition(
            from_state=SessionState.ESTABLISHED,
            to_state=SessionState.SUSPENDED,
            transition_type=TransitionType.ADMIN,
            description="Suspend session",
        )
        self.TRANSITIONS[(SessionState.SUSPENDED, SessionState.ESTABLISHED)] = StateTransition(
            from_state=SessionState.SUSPENDED,
            to_state=SessionState.ESTABLISHED,
            transition_type=TransitionType.ADMIN,
            description="Resume from suspension",
        )
        
        # 构建快速查找映射
        for (from_state, to_state), transition in self.TRANSITIONS.items():
            if from_state not in self.VALID_TRANSITIONS:
                self.VALID_TRANSITIONS[from_state] = set()
            self.VALID_TRANSITIONS[from_state].add(to_state)
    
    def can_transition(self, to_state: SessionState) -> bool:
        """检查状态转移是否合法"""
        return to_state in self.VALID_TRANSITIONS.get(self.current_state, set())
    
    def get_valid_transitions(self) -> Set[SessionState]:
        """获取当前状态可转移的所有状态"""
        return self.VALID_TRANSITIONS.get(self.current_state, set()).copy()
    
    def transition(
        self,
        to_state: SessionState,
        triggered_by: str,
        metadata: Dict[str, Any] = None,
        skip_validation: bool = False,
    ) -> StateEvent:
        """
        执行状态转移
        
        Args:
            to_state: 目标状态
            triggered_by: 触发者标识
            metadata: 转移元数据
            skip_validation: 是否跳过验证
            
        Returns:
            StateEvent: 状态事件
            
        Raises:
            NNException: 非法转移
        """
        metadata = metadata or {}
        from_state = self.current_state
        
        # 检查转移是否合法
        if not skip_validation and not self.can_transition(to_state):
            error_msg = f"Invalid state transition: {from_state.value} -> {to_state.value}"
            logger.error(
                "invalid_state_transition",
                session_id=self.session_id,
                from_state=from_state.value,
                to_state=to_state.value,
                triggered_by=triggered_by,
            )
            
            # 记录失败事件
            self._record_event(
                from_state,
                to_state,
                TransitionType.NORMAL,
                triggered_by,
                metadata,
                validation_result=False,
                error_message=error_msg,
            )
            
            raise NNException(
                NNErrorCode.INVALID_STATE_TRANSITION,
                error_msg,
                {
                    "current_state": from_state.value,
                    "requested_state": to_state.value,
                    "valid_transitions": [s.value for s in self.get_valid_transitions()],
                }
            )
        
        # 获取转移定义
        transition_def = self.TRANSITIONS.get((from_state, to_state))
        
        # 执行预转移动作
        if transition_def and transition_def.pre_action:
            transition_def.pre_action(self, metadata)
        
        # 执行状态退出钩子
        self._execute_exit_hooks(from_state, metadata)
        
        # 执行状态转移
        self.current_state = to_state
        self.updated_at = datetime.utcnow()
        
        # 执行状态进入钩子
        self._execute_enter_hooks(to_state, metadata)
        
        # 执行转移后动作
        if transition_def and transition_def.post_action:
            transition_def.post_action(self, metadata)
        
        # 记录事件
        event = self._record_event(
            from_state,
            to_state,
            transition_def.transition_type if transition_def else TransitionType.NORMAL,
            triggered_by,
            metadata,
        )
        
        # 通知监听器
        self._notify_transition_listeners(event)
        
        logger.info(
            "state_transition",
            session_id=self.session_id,
            from_state=from_state.value,
            to_state=to_state.value,
            triggered_by=triggered_by,
        )
        
        return event
    
    def _record_event(
        self,
        from_state: SessionState,
        to_state: SessionState,
        transition_type: TransitionType,
        triggered_by: str,
        metadata: Dict[str, Any],
        validation_result: bool = True,
        error_message: Optional[str] = None,
    ) -> StateEvent:
        """记录状态事件"""
        self._event_counter += 1
        event_id = f"{self.session_id}:{self._event_counter}"
        
        event = StateEvent(
            event_id=event_id,
            timestamp=datetime.utcnow(),
            from_state=from_state,
            to_state=to_state,
            transition_type=transition_type,
            triggered_by=triggered_by,
            metadata=metadata,
            validation_result=validation_result,
            error_message=error_message,
        )
        
        self._events.append(event)
        return event
    
    def _execute_enter_hooks(self, state: SessionState, metadata: Dict[str, Any]):
        """执行状态进入钩子"""
        hooks = self._state_enter_hooks.get(state, [])
        for hook in hooks:
            try:
                hook(self, metadata)
            except Exception as e:
                logger.error(
                    "enter_hook_error",
                    session_id=self.session_id,
                    state=state.value,
                    error=str(e),
                )
    
    def _execute_exit_hooks(self, state: SessionState, metadata: Dict[str, Any]):
        """执行状态退出钩子"""
        hooks = self._state_exit_hooks.get(state, [])
        for hook in hooks:
            try:
                hook(self, metadata)
            except Exception as e:
                logger.error(
                    "exit_hook_error",
                    session_id=self.session_id,
                    state=state.value,
                    error=str(e),
                )
    
    def _notify_transition_listeners(self, event: StateEvent):
        """通知转移监听器"""
        for listener in self._transition_listeners:
            try:
                listener(event)
            except Exception as e:
                logger.error(
                    "transition_listener_error",
                    session_id=self.session_id,
                    error=str(e),
                )
    
    def register_enter_hook(self, state: SessionState, hook: Callable):
        """注册状态进入钩子"""
        if state not in self._state_enter_hooks:
            self._state_enter_hooks[state] = []
        self._state_enter_hooks[state].append(hook)
    
    def register_exit_hook(self, state: SessionState, hook: Callable):
        """注册状态退出钩子"""
        if state not in self._state_exit_hooks:
            self._state_exit_hooks[state] = []
        self._state_exit_hooks[state].append(hook)
    
    def register_transition_listener(self, listener: Callable):
        """注册转移监听器"""
        self._transition_listeners.append(listener)
    
    def get_history(self) -> List[StateEvent]:
        """获取完整状态转移历史"""
        return self._events.copy()
    
    def get_recent_events(self, count: int = 10) -> List[StateEvent]:
        """获取最近的事件"""
        return self._events[-count:] if self._events else []
    
    def get_events_by_type(self, transition_type: TransitionType) -> List[StateEvent]:
        """获取特定类型的转移事件"""
        return [e for e in self._events if e.transition_type == transition_type]
    
    def is_terminal(self) -> bool:
        """检查是否处于终态"""
        return self.current_state in {SessionState.CLOSED, SessionState.FAILED}
    
    def is_active(self) -> bool:
        """检查是否处于活跃状态"""
        return self.current_state in {
            SessionState.ESTABLISHED,
            SessionState.RUNNING,
            SessionState.PAUSED,
        }
    
    def get_state_duration(self) -> float:
        """获取当前状态持续时间(秒)"""
        return (datetime.utcnow() - self.updated_at).total_seconds()
    
    def get_total_duration(self) -> float:
        """获取会话总持续时间(秒)"""
        return (datetime.utcnow() - self.created_at).total_seconds()
    
    def to_dict(self) -> Dict[str, Any]:
        """转换为字典"""
        return {
            "session_id": self.session_id,
            "current_state": self.current_state.value,
            "created_at": self.created_at.isoformat(),
            "updated_at": self.updated_at.isoformat(),
            "state_duration_seconds": self.get_state_duration(),
            "total_duration_seconds": self.get_total_duration(),
            "is_terminal": self.is_terminal(),
            "is_active": self.is_active(),
            "metadata": self.metadata,
            "event_count": len(self._events),
        }
    
    def export_history(self) -> str:
        """导出历史为JSON字符串"""
        return json.dumps(
            [e.to_dict() for e in self._events],
            indent=2,
            ensure_ascii=False,
        )
    
    @classmethod
    def replay_history(cls, session_id: str, events: List[Dict[str, Any]]) -> "SessionStateMachine":
        """
        重放状态历史
        
        从事件历史重建状态机状态
        """
        if not events:
            return cls(session_id)
        
        # 创建新的状态机
        first_event = StateEvent.from_dict(events[0])
        sm = cls(session_id, first_event.metadata)
        
        # 重放所有转移
        for event_data in events[1:]:
            event = StateEvent.from_dict(event_data)
            if event.validation_result:  # 只重放成功的转移
                sm.current_state = event.to_state
                sm._events.append(event)
        
        logger.info(
            "history_replayed",
            session_id=session_id,
            event_count=len(events),
            final_state=sm.current_state.value,
        )
        
        return sm
    
    def get_stats(self) -> Dict[str, Any]:
        """获取状态统计"""
        state_counts = {}
        for event in self._events:
            state_counts[event.to_state.value] = state_counts.get(event.to_state.value, 0) + 1
        
        transition_counts = {}
        for event in self._events:
            key = f"{event.from_state.value}->{event.to_state.value}"
            transition_counts[key] = transition_counts.get(key, 0) + 1
        
        return {
            "session_id": self.session_id,
            "current_state": self.current_state.value,
            "total_events": len(self._events),
            "state_counts": state_counts,
            "transition_counts": transition_counts,
            "failure_events": len(self.get_events_by_type(TransitionType.FAILURE)),
            "recovery_events": len(self.get_events_by_type(TransitionType.RECOVERY)),
        }


class StateMachineManager:
    """
    状态机管理器
    
    管理多个会话状态机，提供:
    - 状态机创建和销毁
    - 批量操作
    - 统计和监控
    """
    
    def __init__(self):
        self._machines: Dict[str, SessionStateMachine] = {}
        self._global_listeners: List[Callable] = []
        
    def create_machine(
        self,
        session_id: str,
        metadata: Dict[str, Any] = None,
    ) -> SessionStateMachine:
        """创建状态机"""
        sm = SessionStateMachine(session_id, metadata)
        self._machines[session_id] = sm
        
        # 注册全局监听器
        for listener in self._global_listeners:
            sm.register_transition_listener(listener)
        
        logger.info("state_machine_created", session_id=session_id)
        return sm
    
    def get_machine(self, session_id: str) -> Optional[SessionStateMachine]:
        """获取状态机"""
        return self._machines.get(session_id)
    
    def remove_machine(self, session_id: str) -> bool:
        """移除状态机"""
        if session_id in self._machines:
            del self._machines[session_id]
            logger.info("state_machine_removed", session_id=session_id)
            return True
        return False
    
    def register_global_listener(self, listener: Callable):
        """注册全局监听器"""
        self._global_listeners.append(listener)
        for sm in self._machines.values():
            sm.register_transition_listener(listener)
    
    def get_all_machines(self) -> Dict[str, SessionStateMachine]:
        """获取所有状态机"""
        return self._machines.copy()
    
    def get_machines_by_state(self, state: SessionState) -> List[SessionStateMachine]:
        """获取特定状态的状态机"""
        return [sm for sm in self._machines.values() if sm.current_state == state]
    
    def get_stats(self) -> Dict[str, Any]:
        """获取统计信息"""
        state_distribution = {}
        for sm in self._machines.values():
            state = sm.current_state.value
            state_distribution[state] = state_distribution.get(state, 0) + 1
        
        return {
            "total_machines": len(self._machines),
            "state_distribution": state_distribution,
            "terminal_machines": sum(1 for sm in self._machines.values() if sm.is_terminal()),
            "active_machines": sum(1 for sm in self._machines.values() if sm.is_active()),
        }
    
    def cleanup_terminal_machines(self, max_age_seconds: int = 3600):
        """清理终态状态机"""
        now = datetime.utcnow()
        to_remove = [
            sid for sid, sm in self._machines.items()
            if sm.is_terminal() and (now - sm.updated_at).total_seconds() > max_age_seconds
        ]
        for sid in to_remove:
            del self._machines[sid]
        
        logger.info("terminal_machines_cleaned", count=len(to_remove))
        return len(to_remove)
