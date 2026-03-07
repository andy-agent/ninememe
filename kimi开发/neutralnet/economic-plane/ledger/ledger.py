"""
NeutralNet Ledger (Off-chain)
离链账本: WAL + 快照 + 重放恢复
"""

from typing import List, Optional, Dict, Any
from dataclasses import dataclass, field
from datetime import datetime
from enum import Enum
import json
import structlog
from control_plane.models import LedgerEntry, LedgerEntryType, LedgerEntryStatus
from control_plane.error_codes import NNException, NNErrorCode

logger = structlog.get_logger()

class WALOperation(Enum):
    """WAL操作类型"""
    CREATE = "create"
    UPDATE = "update"
    DELETE = "delete"

@dataclass
class WALEntry:
    """WAL条目"""
    operation: WALOperation
    table: str
    record_id: str
    data: Dict[str, Any]
    timestamp: datetime
    sequence_number: int

@dataclass
class Snapshot:
    """快照"""
    sequence_number: int
    timestamp: datetime
    data: Dict[str, Any]

class LedgerWAL:
    """预写日志"""

    def __init__(self, wal_file: str = "ledger.wal"):
        self.wal_file = wal_file
        self._sequence = 0
        self._entries: List[WALEntry] = []

    def append(
        self, 
        operation: WALOperation, 
        table: str, 
        record_id: str, 
        data: Dict[str, Any]
    ) -> WALEntry:
        """追加WAL条目"""
        self._sequence += 1
        entry = WALEntry(
            operation=operation,
            table=table,
            record_id=record_id,
            data=data,
            timestamp=datetime.utcnow(),
            sequence_number=self._sequence
        )
        self._entries.append(entry)
        self._persist(entry)
        return entry

    def _persist(self, entry: WALEntry):
        """持久化WAL条目"""
        with open(self.wal_file, "a") as f:
            f.write(json.dumps({
                "seq": entry.sequence_number,
                "op": entry.operation.value,
                "table": entry.table,
                "id": entry.record_id,
                "data": entry.data,
                "ts": entry.timestamp.isoformat()
            }) + "\n")

    def replay(self) -> List[WALEntry]:
        """重放WAL"""
        entries = []
        try:
            with open(self.wal_file, "r") as f:
                for line in f:
                    if line.strip():
                        data = json.loads(line)
                        entries.append(WALEntry(
                            operation=WALOperation(data["op"]),
                            table=data["table"],
                            record_id=data["id"],
                            data=data["data"],
                            timestamp=datetime.fromisoformat(data["ts"]),
                            sequence_number=data["seq"]
                        ))
        except FileNotFoundError:
            pass
        return entries

class Ledger:
    """离链账本"""

    def __init__(self, wal_file: str = "ledger.wal"):
        self.wal = LedgerWAL(wal_file)
        self._entries: Dict[str, LedgerEntry] = {}
        self._snapshots: List[Snapshot] = []
        self._sequence = 0

    @staticmethod
    def _entry_to_dict(entry: LedgerEntry) -> Dict[str, Any]:
        return {
            "id": entry.id,
            "session_id": entry.session_id,
            "client_id": entry.client_id,
            "host_id": entry.host_id,
            "amount_nc": entry.amount_nc,
            "type": entry.type.value if hasattr(entry.type, "value") else entry.type,
            "status": entry.status.value if hasattr(entry.status, "value") else entry.status,
            "host_share_nc": entry.host_share_nc,
            "platform_share_nc": entry.platform_share_nc,
            "risk_pool_share_nc": entry.risk_pool_share_nc,
            "entry_metadata": entry.entry_metadata or {},
            "settled_at": entry.settled_at.isoformat() if entry.settled_at else None,
        }

    async def create_entry(
        self,
        session_id: str,
        client_id: str,
        host_id: str,
        amount_nc: float,
        entry_type: LedgerEntryType,
        metadata: Dict[str, Any] = None
    ) -> LedgerEntry:
        """创建账本条目"""
        import uuid

        entry_id = str(uuid.uuid4())
        entry = LedgerEntry(
            id=entry_id,
            session_id=session_id,
            client_id=client_id,
            host_id=host_id,
            amount_nc=amount_nc,
            type=entry_type,
            status=LedgerEntryStatus.PENDING,
            entry_metadata=metadata or {}
        )

        # 写入WAL
        self.wal.append(
            WALOperation.CREATE,
            "ledger_entries",
            entry_id,
            self._entry_to_dict(entry)
        )

        self._entries[entry_id] = entry

        logger.info(
            "ledger_entry_created",
            entry_id=entry_id,
            session_id=session_id,
            amount=amount_nc,
            type=entry_type.value
        )

        return entry

    async def settle_entry(self, entry_id: str) -> LedgerEntry:
        """结算条目"""
        if entry_id not in self._entries:
            raise NNException(
                NNErrorCode.LEDGER_INCONSISTENCY,
                f"Ledger entry {entry_id} not found"
            )

        entry = self._entries[entry_id]
        entry.status = LedgerEntryStatus.SETTLED
        entry.settled_at = datetime.utcnow()

        # 写入WAL
        self.wal.append(
            WALOperation.UPDATE,
            "ledger_entries",
            entry_id,
            {"status": LedgerEntryStatus.SETTLED.value}
        )

        logger.info("ledger_entry_settled", entry_id=entry_id)
        return entry

    async def split_settlement(
        self,
        entry_id: str,
        host_ratio: float = 0.8,
        platform_ratio: float = 0.05,
        risk_pool_ratio: float = 0.15
    ) -> LedgerEntry:
        """分账结算"""
        entry = await self.settle_entry(entry_id)

        total = entry.amount_nc
        entry.host_share_nc = round(total * host_ratio, 2)
        entry.platform_share_nc = round(total * platform_ratio, 2)
        entry.risk_pool_share_nc = round(total * risk_pool_ratio, 2)

        # 写入WAL
        self.wal.append(
            WALOperation.UPDATE,
            "ledger_entries",
            entry_id,
            {
                "host_share": entry.host_share_nc,
                "platform_share": entry.platform_share_nc,
                "risk_pool_share": entry.risk_pool_share_nc
            }
        )

        logger.info(
            "settlement_split",
            entry_id=entry_id,
            host=entry.host_share_nc,
            platform=entry.platform_share_nc,
            risk_pool=entry.risk_pool_share_nc
        )

        return entry

    async def create_snapshot(self) -> Snapshot:
        """创建快照"""
        self._sequence += 1
        snapshot = Snapshot(
            sequence_number=self._sequence,
            timestamp=datetime.utcnow(),
            data={
                "entries": {k: self._entry_to_dict(v) for k, v in self._entries.items()},
                "sequence": self._sequence
            }
        )
        self._snapshots.append(snapshot)

        logger.info("snapshot_created", sequence=self._sequence)
        return snapshot

    async def recover_from_snapshot(self, snapshot: Snapshot):
        """从快照恢复"""
        recovered: Dict[str, LedgerEntry] = {}
        for key, value in snapshot.data.get("entries", {}).items():
            settled_at = datetime.fromisoformat(value["settled_at"]) if value.get("settled_at") else None
            entry = LedgerEntry(
                id=value["id"],
                session_id=value["session_id"],
                client_id=value["client_id"],
                host_id=value["host_id"],
                amount_nc=value["amount_nc"],
                type=LedgerEntryType(value["type"]),
                status=LedgerEntryStatus(value["status"]),
                entry_metadata=value.get("entry_metadata", {}),
            )
            entry.host_share_nc = value.get("host_share_nc", 0.0)
            entry.platform_share_nc = value.get("platform_share_nc", 0.0)
            entry.risk_pool_share_nc = value.get("risk_pool_share_nc", 0.0)
            entry.settled_at = settled_at
            recovered[key] = entry
        self._entries = recovered
        self._sequence = snapshot.sequence_number

        logger.info("recovered_from_snapshot", sequence=self._sequence)

    async def verify_consistency(self) -> bool:
        """验证账本一致性"""
        total_host = sum(e.host_share_nc for e in self._entries.values())
        total_platform = sum(e.platform_share_nc for e in self._entries.values())
        total_risk = sum(e.risk_pool_share_nc for e in self._entries.values())
        total_amount = sum(e.amount_nc for e in self._entries.values())

        # 验证分账总和等于总金额
        split_total = total_host + total_platform + total_risk

        if abs(split_total - total_amount) > 0.01:
            logger.error(
                "ledger_inconsistency_detected",
                total_amount=total_amount,
                split_total=split_total
            )
            return False

        return True
