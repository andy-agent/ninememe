"""
Session State Machine Implementation

State Machine Definition:
NEW -> DISCOVERED -> HANDSHAKE_PENDING -> ESTABLISHED -> RUNNING -> SETTLING -> CLOSED

Any state can transition to FAILED (terminal state).
CLOSED and FAILED are terminal states.

All transitions must be validated and logged.
"""

from enum import Enum, auto
from dataclasses import dataclass, field
from typing import Dict, Set, List, Optional, Any, Callable
from datetime import datetime
import json
import logging

from ..errors import InvalidStateTransitionError, NeutralNetError, ErrorCode

logger = logging.getLogger(__name__)


class SessionState(Enum):
    """Session states"""
    NEW = "NEW"
    DISCOVERED = "DISCOVERED"
    HANDSHAKE_PENDING = "HANDSHAKE_PENDING"
    ESTABLISHED = "ESTABLISHED"
    RUNNING = "RUNNING"
    SETTLING = "SETTLING"
    CLOSED = "CLOSED"
    FAILED = "FAILED"
    
    @classmethod
    def from_string(cls, state_str: str) -> "SessionState":
        """Create state from string"""
        try:
            return cls(state_str.upper())
        except ValueError:
            raise InvalidStateTransitionError(
                message=f"Invalid state: {state_str}",
                details={"invalid_state": state_str}
            )


class SessionEvent(Enum):
    """Events that trigger state transitions"""
    DISCOVER = "DISCOVER"
    HANDSHAKE_INIT = "HANDSHAKE_INIT"
    HANDSHAKE_SUCCESS = "HANDSHAKE_SUCCESS"
    HANDSHAKE_FAILURE = "HANDSHAKE_FAILURE"
    INVOKE = "INVOKE"
    INVOKE_SUCCESS = "INVOKE_SUCCESS"
    INVOKE_FAILURE = "INVOKE_FAILURE"
    SETTLE = "SETTLE"
    SETTLE_SUCCESS = "SETTLE_SUCCESS"
    CLOSE = "CLOSE"
    TIMEOUT = "TIMEOUT"
    ERROR = "ERROR"
    CANCEL = "CANCEL"
    
    @classmethod
    def from_string(cls, event_str: str) -> "SessionEvent":
        """Create event from string"""
        try:
            return cls(event_str.upper())
        except ValueError:
            raise InvalidStateTransitionError(
                message=f"Invalid event: {event_str}",
                details={"invalid_event": event_str}
            )


@dataclass
class TransitionResult:
    """Result of a state transition"""
    success: bool
    from_state: SessionState
    to_state: Optional[SessionState]
    event: SessionEvent
    message: str
    timestamp: datetime = field(default_factory=datetime.utcnow)
    context: Dict[str, Any] = field(default_factory=dict)
    
    def to_dict(self) -> Dict[str, Any]:
        """Convert to dictionary"""
        return {
            "success": self.success,
            "from_state": self.from_state.value,
            "to_state": self.to_state.value if self.to_state else None,
            "event": self.event.value,
            "message": self.message,
            "timestamp": self.timestamp.isoformat(),
            "context": self.context,
        }
    
    def to_json(self) -> str:
        """Convert to JSON string"""
        return json.dumps(self.to_dict(), default=str)


class StateTransitionError(NeutralNetError):
    """Error for invalid state transitions"""
    error_code = ErrorCode.INVALID_STATE_TRANSITION


class StateMachine:
    """
    Session State Machine
    
    Implements the complete state transition logic with validation,
    logging, and hooks for custom behavior.
    """
    
    # Define valid state transitions
    # Format: {current_state: {event: next_state}}
    TRANSITIONS: Dict[SessionState, Dict[SessionEvent, SessionState]] = {
        SessionState.NEW: {
            SessionEvent.DISCOVER: SessionState.DISCOVERED,
            SessionEvent.ERROR: SessionState.FAILED,
            SessionEvent.CANCEL: SessionState.CLOSED,
        },
        SessionState.DISCOVERED: {
            SessionEvent.HANDSHAKE_INIT: SessionState.HANDSHAKE_PENDING,
            SessionEvent.ERROR: SessionState.FAILED,
            SessionEvent.TIMEOUT: SessionState.FAILED,
            SessionEvent.CANCEL: SessionState.CLOSED,
        },
        SessionState.HANDSHAKE_PENDING: {
            SessionEvent.HANDSHAKE_SUCCESS: SessionState.ESTABLISHED,
            SessionEvent.HANDSHAKE_FAILURE: SessionState.FAILED,
            SessionEvent.ERROR: SessionState.FAILED,
            SessionEvent.TIMEOUT: SessionState.FAILED,
            SessionEvent.CANCEL: SessionState.CLOSED,
        },
        SessionState.ESTABLISHED: {
            SessionEvent.INVOKE: SessionState.RUNNING,
            SessionEvent.ERROR: SessionState.FAILED,
            SessionEvent.TIMEOUT: SessionState.FAILED,
            SessionEvent.CANCEL: SessionState.CLOSED,
        },
        SessionState.RUNNING: {
            SessionEvent.INVOKE_SUCCESS: SessionState.RUNNING,  # Can stay in RUNNING
            SessionEvent.INVOKE_FAILURE: SessionState.FAILED,
            SessionEvent.SETTLE: SessionState.SETTLING,
            SessionEvent.ERROR: SessionState.FAILED,
            SessionEvent.TIMEOUT: SessionState.FAILED,
            SessionEvent.CANCEL: SessionState.SETTLING,
        },
        SessionState.SETTLING: {
            SessionEvent.SETTLE_SUCCESS: SessionState.CLOSED,
            SessionEvent.ERROR: SessionState.FAILED,
            SessionEvent.TIMEOUT: SessionState.FAILED,
        },
        SessionState.CLOSED: {
            # Terminal state - no valid transitions except to FAILED
            SessionEvent.ERROR: SessionState.FAILED,
        },
        SessionState.FAILED: {
            # Terminal state - no valid transitions
        },
    }
    
    # Terminal states
    TERMINAL_STATES: Set[SessionState] = {SessionState.CLOSED, SessionState.FAILED}
    
    def __init__(self):
        self._transition_hooks: Dict[str, List[Callable]] = {
            "before": [],
            "after": [],
        }
        self._state_hooks: Dict[SessionState, List[Callable]] = {}
    
    def register_transition_hook(
        self,
        hook: Callable[[SessionState, SessionEvent, SessionState, Dict[str, Any]], None],
        when: str = "after"
    ) -> None:
        """
        Register a hook to be called on state transitions
        
        Args:
            hook: Function to call. Signature: (from_state, event, to_state, context)
            when: "before" or "after" the transition
        """
        if when not in ("before", "after"):
            raise ValueError(f"Invalid hook timing: {when}")
        self._transition_hooks[when].append(hook)
    
    def register_state_hook(
        self,
        state: SessionState,
        hook: Callable[[SessionState, Dict[str, Any]], None]
    ) -> None:
        """
        Register a hook to be called when entering a specific state
        
        Args:
            state: The state to hook into
            hook: Function to call. Signature: (state, context)
        """
        if state not in self._state_hooks:
            self._state_hooks[state] = []
        self._state_hooks[state].append(hook)
    
    def validate_transition(
        self,
        current_state: SessionState,
        event: SessionEvent
    ) -> Optional[SessionState]:
        """
        Validate if a transition is allowed
        
        Args:
            current_state: Current session state
            event: Event triggering the transition
            
        Returns:
            Next state if valid, None if invalid
        """
        if current_state in self.TERMINAL_STATES:
            logger.warning(f"Cannot transition from terminal state: {current_state.value}")
            return None
        
        valid_transitions = self.TRANSITIONS.get(current_state, {})
        return valid_transitions.get(event)
    
    def transition(
        self,
        current_state: SessionState,
        event: SessionEvent,
        context: Optional[Dict[str, Any]] = None,
        triggered_by: str = "system"
    ) -> TransitionResult:
        """
        Execute a state transition
        
        Args:
            current_state: Current session state
            event: Event triggering the transition
            context: Additional context for the transition
            triggered_by: Identifier of what triggered the transition
            
        Returns:
            TransitionResult with success status and details
        """
        context = context or {}
        context["triggered_by"] = triggered_by
        
        # Validate transition
        next_state = self.validate_transition(current_state, event)
        
        if next_state is None:
            error_msg = (
                f"Invalid transition: {current_state.value} -> [{event.value}] "
                f"Valid events: {[e.value for e in self.TRANSITIONS.get(current_state, {})]}"
            )
            logger.error(error_msg)
            return TransitionResult(
                success=False,
                from_state=current_state,
                to_state=None,
                event=event,
                message=error_msg,
                context=context,
            )
        
        # Execute before hooks
        for hook in self._transition_hooks["before"]:
            try:
                hook(current_state, event, next_state, context)
            except Exception as e:
                logger.error(f"Before-transition hook failed: {e}")
        
        # Execute state hooks for the new state
        for hook in self._state_hooks.get(next_state, []):
            try:
                hook(next_state, context)
            except Exception as e:
                logger.error(f"State hook failed for {next_state.value}: {e}")
        
        # Execute after hooks
        for hook in self._transition_hooks["after"]:
            try:
                hook(current_state, event, next_state, context)
            except Exception as e:
                logger.error(f"After-transition hook failed: {e}")
        
        success_msg = f"Transition successful: {current_state.value} -> {next_state.value} (event: {event.value})"
        logger.info(success_msg)
        
        return TransitionResult(
            success=True,
            from_state=current_state,
            to_state=next_state,
            event=event,
            message=success_msg,
            context=context,
        )
    
    def can_transition(self, current_state: SessionState, event: SessionEvent) -> bool:
        """Check if a transition is possible without executing it"""
        return self.validate_transition(current_state, event) is not None
    
    def get_valid_events(self, current_state: SessionState) -> List[SessionEvent]:
        """Get list of valid events for the current state"""
        return list(self.TRANSITIONS.get(current_state, {}).keys())
    
    def get_valid_transitions(self, current_state: SessionState) -> Dict[SessionEvent, SessionState]:
        """Get valid transitions for the current state"""
        return self.TRANSITIONS.get(current_state, {}).copy()
    
    def is_terminal_state(self, state: SessionState) -> bool:
        """Check if state is terminal"""
        return state in self.TERMINAL_STATES
    
    def get_state_path(self, from_state: SessionState, to_state: SessionState) -> List[SessionEvent]:
        """
        Find a path of events from from_state to to_state
        
        Returns:
            List of events to transition through, or empty list if no path exists
        """
        # BFS to find shortest path
        visited = {from_state}
        queue = [(from_state, [])]
        
        while queue:
            current, path = queue.pop(0)
            
            if current == to_state:
                return path
            
            for event, next_state in self.TRANSITIONS.get(current, {}).items():
                if next_state not in visited:
                    visited.add(next_state)
                    queue.append((next_state, path + [event]))
        
        return []
    
    @classmethod
    def get_all_states(cls) -> List[SessionState]:
        """Get all possible states"""
        return list(SessionState)
    
    @classmethod
    def get_all_events(cls) -> List[SessionEvent]:
        """Get all possible events"""
        return list(SessionEvent)


# Singleton state machine instance
_state_machine: Optional[StateMachine] = None


def get_state_machine() -> StateMachine:
    """Get the global state machine instance"""
    global _state_machine
    if _state_machine is None:
        _state_machine = StateMachine()
    return _state_machine


def reset_state_machine() -> None:
    """Reset the global state machine instance (for testing)"""
    global _state_machine
    _state_machine = None


# Convenience functions

def validate_state_transition(
    current_state: str,
    event: str
) -> Optional[str]:
    """
    Validate a state transition from string inputs
    
    Args:
        current_state: Current state as string
        event: Event as string
        
    Returns:
        Next state as string if valid, None if invalid
    """
    try:
        state = SessionState.from_string(current_state)
        evt = SessionEvent.from_string(event)
        result = get_state_machine().validate_transition(state, evt)
        return result.value if result else None
    except InvalidStateTransitionError:
        return None


def execute_state_transition(
    current_state: str,
    event: str,
    context: Optional[Dict[str, Any]] = None,
    triggered_by: str = "system"
) -> TransitionResult:
    """
    Execute a state transition from string inputs
    
    Args:
        current_state: Current state as string
        event: Event as string
        context: Additional context
        triggered_by: Who triggered the transition
        
    Returns:
        TransitionResult
    """
    state = SessionState.from_string(current_state)
    evt = SessionEvent.from_string(event)
    return get_state_machine().transition(state, evt, context, triggered_by)
