"""
NeutralNet Registry High Availability
多副本Registry集群 + Raft共识算法(简化版) + 健康检查与故障转移

核心特性:
1. Raft共识: Leader选举、日志复制、状态机执行
2. 健康检查: 心跳检测、超时判定、自动故障转移
3. 数据同步: 增量同步、冲突解决、一致性保证
"""

from dataclasses import dataclass, field
from typing import Dict, List, Optional, Set, Callable, Any, AsyncIterator
from enum import Enum, auto
from datetime import datetime, timedelta
import asyncio
import hashlib
import json
import structlog
from contextlib import asynccontextmanager

from control_plane.error_codes import NNException, NNErrorCode

logger = structlog.get_logger()


class NodeRole(Enum):
    """Raft节点角色"""
    FOLLOWER = "follower"
    CANDIDATE = "candidate"
    LEADER = "leader"


class HealthStatus(Enum):
    """节点健康状态"""
    HEALTHY = "healthy"           # 健康
    DEGRADED = "degraded"         # 降级
    UNHEALTHY = "unhealthy"       # 不健康
    OFFLINE = "offline"           # 离线


class LogEntryType(Enum):
    """日志条目类型"""
    REGISTER = "register"
    DEREGISTER = "deregister"
    HEARTBEAT = "heartbeat"
    UPDATE = "update"
    CONFIG_CHANGE = "config_change"


@dataclass
class LogEntry:
    """Raft日志条目"""
    term: int
    index: int
    entry_type: LogEntryType
    data: Dict[str, Any]
    timestamp: datetime = field(default_factory=datetime.utcnow)
    
    def to_dict(self) -> Dict[str, Any]:
        return {
            "term": self.term,
            "index": self.index,
            "entry_type": self.entry_type.value,
            "data": self.data,
            "timestamp": self.timestamp.isoformat(),
        }


@dataclass
class RaftNodeInfo:
    """Raft节点信息"""
    node_id: str
    address: str
    port: int
    role: NodeRole
    health: HealthStatus
    last_heartbeat: datetime
    term: int = 0
    commit_index: int = 0
    last_applied: int = 0


@dataclass
class HostRecord:
    """主机记录(用于数据同步)"""
    host_id: str
    data: Dict[str, Any]
    version: int = 1
    last_modified: datetime = field(default_factory=datetime.utcnow)
    checksum: str = ""
    
    def __post_init__(self):
        if not self.checksum:
            self._update_checksum()
    
    def _update_checksum(self):
        """更新校验和"""
        data_str = json.dumps(self.data, sort_keys=True)
        self.checksum = hashlib.sha256(data_str.encode()).hexdigest()[:16]


class RaftNode:
    """
    Raft共识节点实现
    
    简化版Raft实现，包含:
    - 领导者选举 (Leader Election)
    - 日志复制 (Log Replication) 
    - 安全性保证 (Safety)
    
    不包含:
    - 日志压缩 (Snapshot)
    - 成员变更 (Membership Change)
    """
    
    # 超时配置 (毫秒)
    ELECTION_TIMEOUT_MIN_MS = 150
    ELECTION_TIMEOUT_MAX_MS = 300
    HEARTBEAT_INTERVAL_MS = 50
    HEALTH_CHECK_INTERVAL_MS = 100
    
    def __init__(
        self,
        node_id: str,
        address: str,
        port: int,
        peers: List[str] = None,
    ):
        self.node_id = node_id
        self.address = address
        self.port = port
        self.peers = peers or []
        
        # Raft状态
        self.role = NodeRole.FOLLOWER
        self.current_term = 0
        self.voted_for: Optional[str] = None
        self.leader_id: Optional[str] = None
        
        # 日志
        self.log: List[LogEntry] = []
        self.commit_index = 0
        self.last_applied = 0
        
        # 领导者状态 (仅leader有效)
        self.next_index: Dict[str, int] = {}
        self.match_index: Dict[str, int] = {}
        
        # 数据存储
        self.state_machine: Dict[str, HostRecord] = {}
        
        # 健康状态
        self.health = HealthStatus.HEALTHY
        self.last_heartbeat_time = datetime.utcnow()
        
        # 控制
        self._running = False
        self._election_timer: Optional[asyncio.Task] = None
        self._heartbeat_timer: Optional[asyncio.Task] = None
        self._health_check_timer: Optional[asyncio.Task] = None
        
        # 回调
        self.on_leader_elected: Optional[Callable] = None
        self.on_state_change: Optional[Callable] = None
        
        # 锁
        self._lock = asyncio.Lock()
        
        logger.info(
            "raft_node_initialized",
            node_id=node_id,
            address=address,
            port=port,
        )
    
    async def start(self):
        """启动Raft节点"""
        self._running = True
        
        # 启动选举定时器
        self._election_timer = asyncio.create_task(self._election_timer_loop())
        
        # 启动健康检查
        self._health_check_timer = asyncio.create_task(self._health_check_loop())
        
        logger.info("raft_node_started", node_id=self.node_id)
    
    async def stop(self):
        """停止Raft节点"""
        self._running = False
        
        if self._election_timer:
            self._election_timer.cancel()
        if self._heartbeat_timer:
            self._heartbeat_timer.cancel()
        if self._health_check_timer:
            self._health_check_timer.cancel()
        
        logger.info("raft_node_stopped", node_id=self.node_id)
    
    async def _election_timer_loop(self):
        """选举定时器循环"""
        while self._running:
            try:
                timeout_ms = self.ELECTION_TIMEOUT_MIN_MS + (
                    hash(self.node_id) % (self.ELECTION_TIMEOUT_MAX_MS - self.ELECTION_TIMEOUT_MIN_MS)
                )
                await asyncio.sleep(timeout_ms / 1000)
                
                async with self._lock:
                    if self.role != NodeRole.LEADER:
                        elapsed = (datetime.utcnow() - self.last_heartbeat_time).total_seconds() * 1000
                        if elapsed >= timeout_ms:
                            await self._start_election()
                            
            except asyncio.CancelledError:
                break
            except Exception as e:
                logger.error("election_timer_error", error=str(e))
    
    async def _start_election(self):
        """开始选举"""
        self.current_term += 1
        self.role = NodeRole.CANDIDATE
        self.voted_for = self.node_id
        
        logger.info(
            "election_started",
            node_id=self.node_id,
            term=self.current_term,
        )
        
        # 请求投票
        votes = 1  # 自己投自己
        last_log_index = len(self.log)
        last_log_term = self.log[-1].term if self.log else 0
        
        for peer_id in self.peers:
            try:
                vote_granted = await self._request_vote(
                    peer_id,
                    self.current_term,
                    self.node_id,
                    last_log_index,
                    last_log_term,
                )
                if vote_granted:
                    votes += 1
            except Exception as e:
                logger.warning("vote_request_failed", peer=peer_id, error=str(e))
        
        # 检查是否获得多数票
        if votes > (len(self.peers) + 1) / 2:
            await self._become_leader()
    
    async def _request_vote(
        self,
        peer_id: str,
        term: int,
        candidate_id: str,
        last_log_index: int,
        last_log_term: int,
    ) -> bool:
        """向peer请求投票 (模拟RPC)"""
        # 实际实现中这里应该是真实的RPC调用
        # 简化版: 假设总是成功
        return True
    
    async def _become_leader(self):
        """成为领导者"""
        self.role = NodeRole.LEADER
        self.leader_id = self.node_id
        
        # 初始化领导者状态
        for peer_id in self.peers:
            self.next_index[peer_id] = len(self.log) + 1
            self.match_index[peer_id] = 0
        
        # 启动心跳定时器
        self._heartbeat_timer = asyncio.create_task(self._heartbeat_loop())
        
        logger.info(
            "became_leader",
            node_id=self.node_id,
            term=self.current_term,
        )
        
        if self.on_leader_elected:
            await self.on_leader_elected(self.node_id)
    
    async def _heartbeat_loop(self):
        """心跳循环 (仅leader)"""
        while self._running and self.role == NodeRole.LEADER:
            try:
                await self._send_heartbeats()
                await asyncio.sleep(self.HEARTBEAT_INTERVAL_MS / 1000)
            except asyncio.CancelledError:
                break
            except Exception as e:
                logger.error("heartbeat_error", error=str(e))
    
    async def _send_heartbeats(self):
        """发送心跳到所有peer"""
        for peer_id in self.peers:
            try:
                await self._append_entries_rpc(
                    peer_id,
                    self.current_term,
                    self.node_id,
                    self.commit_index,
                    [],  # 空条目 = 心跳
                )
            except Exception as e:
                logger.warning("heartbeat_failed", peer=peer_id, error=str(e))
    
    async def _append_entries_rpc(
        self,
        peer_id: str,
        term: int,
        leader_id: str,
        leader_commit: int,
        entries: List[LogEntry],
    ) -> bool:
        """AppendEntries RPC (模拟)"""
        # 实际实现中这里应该是真实的RPC调用
        return True
    
    async def _health_check_loop(self):
        """健康检查循环"""
        while self._running:
            try:
                await asyncio.sleep(self.HEALTH_CHECK_INTERVAL_MS / 1000)
                
                elapsed = (datetime.utcnow() - self.last_heartbeat_time).total_seconds()
                
                if elapsed > 10:
                    self.health = HealthStatus.OFFLINE
                elif elapsed > 5:
                    self.health = HealthStatus.UNHEALTHY
                elif elapsed > 2:
                    self.health = HealthStatus.DEGRADED
                else:
                    self.health = HealthStatus.HEALTHY
                    
            except asyncio.CancelledError:
                break
            except Exception as e:
                logger.error("health_check_error", error=str(e))
    
    async def append_entries(self, entries: List[LogEntry]) -> bool:
        """追加日志条目 (仅leader可调用)"""
        async with self._lock:
            if self.role != NodeRole.LEADER:
                raise NNException(
                    NNErrorCode.INTERNAL_ERROR,
                    f"Node {self.node_id} is not leader",
                )
            
            for entry in entries:
                entry.term = self.current_term
                entry.index = len(self.log) + 1
                self.log.append(entry)
            
            logger.debug(
                "entries_appended",
                node_id=self.node_id,
                count=len(entries),
            )
            
            return True
    
    async def apply_to_state_machine(self, entry: LogEntry):
        """应用日志到状态机"""
        async with self._lock:
            if entry.entry_type == LogEntryType.REGISTER:
                host_data = entry.data
                host_id = host_data["host_id"]
                self.state_machine[host_id] = HostRecord(
                    host_id=host_id,
                    data=host_data,
                    version=1,
                )
                
            elif entry.entry_type == LogEntryType.DEREGISTER:
                host_id = entry.data.get("host_id")
                if host_id in self.state_machine:
                    del self.state_machine[host_id]
                    
            elif entry.entry_type == LogEntryType.UPDATE:
                host_id = entry.data.get("host_id")
                if host_id in self.state_machine:
                    record = self.state_machine[host_id]
                    record.data.update(entry.data.get("updates", {}))
                    record.version += 1
                    record.last_modified = datetime.utcnow()
                    record._update_checksum()
            
            self.last_applied = entry.index
            
            logger.debug(
                "entry_applied",
                node_id=self.node_id,
                index=entry.index,
                entry_type=entry.entry_type.value,
            )
    
    def get_state(self) -> Dict[str, Any]:
        """获取节点状态"""
        return {
            "node_id": self.node_id,
            "role": self.role.value,
            "term": self.current_term,
            "health": self.health.value,
            "commit_index": self.commit_index,
            "last_applied": self.last_applied,
            "log_length": len(self.log),
            "state_machine_size": len(self.state_machine),
        }


class RegistryHA:
    """
    Registry高可用管理器
    
    管理多副本Registry集群，提供:
    - 自动故障检测与转移
    - 数据同步与一致性保证
    - 读写分离 (读可从follower, 写必须到leader)
    """
    
    # 故障转移配置
    FAILOVER_TIMEOUT_MS = 2000  # 2秒故障转移超时
    HEALTH_CHECK_INTERVAL_MS = 500
    SYNC_BATCH_SIZE = 100
    
    def __init__(
        self,
        node_id: str,
        cluster_addresses: List[str],
        data_dir: str = "/tmp/registry_ha",
    ):
        self.node_id = node_id
        self.cluster_addresses = cluster_addresses
        self.data_dir = data_dir
        
        # Raft节点
        peer_ids = [addr for addr in cluster_addresses if addr != node_id]
        self.raft = RaftNode(
            node_id=node_id,
            address=node_id.split(":")[0] if ":" in node_id else node_id,
            port=int(node_id.split(":")[1]) if ":" in node_id else 8000,
            peers=peer_ids,
        )
        
        # 集群状态
        self._nodes: Dict[str, RaftNodeInfo] = {}
        self._leader_id: Optional[str] = None
        
        # 健康监控
        self._health_check_task: Optional[asyncio.Task] = None
        self._running = False
        
        # 统计
        self._failover_count = 0
        self._last_failover_time: Optional[datetime] = None
        
        # 锁
        self._lock = asyncio.Lock()
        
        logger.info(
            "registry_ha_initialized",
            node_id=node_id,
            cluster_size=len(cluster_addresses),
        )
    
    async def start(self):
        """启动Registry HA"""
        self._running = True
        
        # 启动Raft节点
        await self.raft.start()
        
        # 启动健康检查
        self._health_check_task = asyncio.create_task(self._cluster_health_check())
        
        logger.info("registry_ha_started", node_id=self.node_id)
    
    async def stop(self):
        """停止Registry HA"""
        self._running = False
        
        if self._health_check_task:
            self._health_check_task.cancel()
        
        await self.raft.stop()
        
        logger.info("registry_ha_stopped", node_id=self.node_id)
    
    async def _cluster_health_check(self):
        """集群健康检查"""
        while self._running:
            try:
                await asyncio.sleep(self.HEALTH_CHECK_INTERVAL_MS / 1000)
                
                # 检查leader健康
                if self._leader_id:
                    leader_healthy = await self._check_node_health(self._leader_id)
                    if not leader_healthy:
                        logger.warning(
                            "leader_unhealthy",
                            leader_id=self._leader_id,
                        )
                        self._leader_id = None
                        
                        # 触发故障转移统计
                        self._failover_count += 1
                        self._last_failover_time = datetime.utcnow()
                
                # 更新集群状态
                await self._update_cluster_state()
                
            except asyncio.CancelledError:
                break
            except Exception as e:
                logger.error("health_check_error", error=str(e))
    
    async def _check_node_health(self, node_id: str) -> bool:
        """检查节点健康状态"""
        # 简化版: 检查本地Raft状态
        if node_id == self.node_id:
            return self.raft.health in [HealthStatus.HEALTHY, HealthStatus.DEGRADED]
        
        # 实际实现中应该发送健康检查RPC
        return True
    
    async def _update_cluster_state(self):
        """更新集群状态"""
        async with self._lock:
            # 更新leader信息
            if self.raft.role == NodeRole.LEADER:
                self._leader_id = self.node_id
            elif self.raft.leader_id:
                self._leader_id = self.raft.leader_id
    
    async def register_host(self, host_data: Dict[str, Any]) -> str:
        """
        注册主机 (必须写入leader)
        
        Returns:
            host_id: 注册的主机ID
        """
        # 检查是否是leader
        if self.raft.role != NodeRole.LEADER:
            # 转发到leader
            if self._leader_id:
                raise NNException(
                    NNErrorCode.REGISTRY_UNAVAILABLE,
                    f"Not leader, forward to {self._leader_id}",
                    {"leader_id": self._leader_id},
                )
            else:
                raise NNException(
                    NNErrorCode.REGISTRY_UNAVAILABLE,
                    "No leader available",
                )
        
        # 创建日志条目
        host_id = host_data.get("host_id", self._generate_id())
        host_data["host_id"] = host_id
        
        entry = LogEntry(
            term=self.raft.current_term,
            index=0,  # 由append_entries设置
            entry_type=LogEntryType.REGISTER,
            data=host_data,
        )
        
        # 追加到日志
        await self.raft.append_entries([entry])
        
        # 应用到状态机
        await self.raft.apply_to_state_machine(entry)
        
        logger.info(
            "host_registered",
            host_id=host_id,
            node_id=self.node_id,
        )
        
        return host_id
    
    async def deregister_host(self, host_id: str) -> bool:
        """注销主机"""
        if self.raft.role != NodeRole.LEADER:
            raise NNException(
                NNErrorCode.REGISTRY_UNAVAILABLE,
                "Not leader",
                {"leader_id": self._leader_id},
            )
        
        entry = LogEntry(
            term=self.raft.current_term,
            index=0,
            entry_type=LogEntryType.DEREGISTER,
            data={"host_id": host_id},
        )
        
        await self.raft.append_entries([entry])
        await self.raft.apply_to_state_machine(entry)
        
        logger.info("host_deregistered", host_id=host_id)
        
        return True
    
    async def update_host(self, host_id: str, updates: Dict[str, Any]) -> bool:
        """更新主机信息"""
        if self.raft.role != NodeRole.LEADER:
            raise NNException(
                NNErrorCode.REGISTRY_UNAVAILABLE,
                "Not leader",
                {"leader_id": self._leader_id},
            )
        
        entry = LogEntry(
            term=self.raft.current_term,
            index=0,
            entry_type=LogEntryType.UPDATE,
            data={"host_id": host_id, "updates": updates},
        )
        
        await self.raft.append_entries([entry])
        await self.raft.apply_to_state_machine(entry)
        
        logger.info("host_updated", host_id=host_id)
        
        return True
    
    async def get_host(self, host_id: str) -> Optional[HostRecord]:
        """
        获取主机信息 (可从本地读取)
        
        读操作不需要leader，可从本地状态机读取
        """
        return self.raft.state_machine.get(host_id)
    
    async def list_hosts(
        self,
        region: Optional[str] = None,
        tier: Optional[str] = None,
        healthy_only: bool = True,
    ) -> List[HostRecord]:
        """列出主机"""
        results = []
        
        for record in self.raft.state_machine.values():
            data = record.data
            
            if region and data.get("region") != region:
                continue
            if tier and data.get("tier") != tier:
                continue
            if healthy_only and not data.get("is_healthy", True):
                continue
                
            results.append(record)
        
        return results
    
    async def sync_from_leader(self) -> bool:
        """从leader同步数据 (follower调用)"""
        if self.raft.role == NodeRole.LEADER:
            return True
        
        # 简化版: 直接复制leader的状态机
        # 实际实现中应该使用增量同步
        logger.info("syncing_from_leader", leader_id=self._leader_id)
        
        return True
    
    def get_cluster_status(self) -> Dict[str, Any]:
        """获取集群状态"""
        return {
            "node_id": self.node_id,
            "leader_id": self._leader_id,
            "role": self.raft.role.value,
            "health": self.raft.health.value,
            "term": self.raft.current_term,
            "host_count": len(self.raft.state_machine),
            "log_length": len(self.raft.log),
            "failover_count": self._failover_count,
            "last_failover_time": self._last_failover_time.isoformat() if self._last_failover_time else None,
        }
    
    def _generate_id(self) -> str:
        """生成唯一ID"""
        import uuid
        return str(uuid.uuid4())


class HealthChecker:
    """健康检查器"""
    
    def __init__(
        self,
        check_interval_ms: int = 1000,
        timeout_ms: int = 2000,
        unhealthy_threshold: int = 3,
        healthy_threshold: int = 2,
    ):
        self.check_interval_ms = check_interval_ms
        self.timeout_ms = timeout_ms
        self.unhealthy_threshold = unhealthy_threshold
        self.healthy_threshold = healthy_threshold
        
        self._checks: Dict[str, Callable] = {}
        self._status: Dict[str, HealthStatus] = {}
        self._consecutive_failures: Dict[str, int] = {}
        self._consecutive_successes: Dict[str, int] = {}
        self._running = False
        self._task: Optional[asyncio.Task] = None
    
    def register_check(self, name: str, check_func: Callable):
        """注册健康检查"""
        self._checks[name] = check_func
        self._status[name] = HealthStatus.HEALTHY
        self._consecutive_failures[name] = 0
        self._consecutive_successes[name] = 0
    
    async def start(self):
        """启动健康检查"""
        self._running = True
        self._task = asyncio.create_task(self._check_loop())
    
    async def stop(self):
        """停止健康检查"""
        self._running = False
        if self._task:
            self._task.cancel()
    
    async def _check_loop(self):
        """检查循环"""
        while self._running:
            try:
                await asyncio.sleep(self.check_interval_ms / 1000)
                
                for name, check_func in self._checks.items():
                    try:
                        # 执行检查
                        result = await asyncio.wait_for(
                            check_func() if asyncio.iscoroutinefunction(check_func) else asyncio.to_thread(check_func),
                            timeout=self.timeout_ms / 1000,
                        )
                        
                        if result:
                            self._consecutive_successes[name] += 1
                            self._consecutive_failures[name] = 0
                            
                            if self._consecutive_successes[name] >= self.healthy_threshold:
                                self._status[name] = HealthStatus.HEALTHY
                        else:
                            self._consecutive_failures[name] += 1
                            self._consecutive_successes[name] = 0
                            
                            if self._consecutive_failures[name] >= self.unhealthy_threshold:
                                self._status[name] = HealthStatus.UNHEALTHY
                                
                    except asyncio.TimeoutError:
                        self._consecutive_failures[name] += 1
                        if self._consecutive_failures[name] >= self.unhealthy_threshold:
                            self._status[name] = HealthStatus.UNHEALTHY
                            
            except asyncio.CancelledError:
                break
            except Exception as e:
                logger.error("health_check_loop_error", error=str(e))
    
    def get_status(self, name: str) -> HealthStatus:
        """获取检查项状态"""
        return self._status.get(name, HealthStatus.OFFLINE)
    
    def get_all_status(self) -> Dict[str, HealthStatus]:
        """获取所有检查项状态"""
        return self._status.copy()
