"""
Test Ledger - TC-060~062
"""

import pytest
import asyncio
import os
import tempfile
from datetime import datetime
from economic_plane.ledger.ledger import Ledger, LedgerWAL, WALEntry, WALOperation
from control_plane.models import LedgerEntry, LedgerEntryType, LedgerEntryStatus
from control_plane.error_codes import NNException, NNErrorCode

class TestLedger:
    """账本测试"""

    @pytest.fixture
    async def ledger(self):
        """创建测试用Ledger"""
        with tempfile.NamedTemporaryFile(delete=False) as f:
            wal_file = f.name

        ledger = Ledger(wal_file)
        yield ledger

        # 清理
        if os.path.exists(wal_file):
            os.unlink(wal_file)

    @pytest.mark.asyncio
    async def test_create_entry(self, ledger):
        """TC-060: 创建账本条目"""
        entry = await ledger.create_entry(
            session_id="session-1",
            client_id="client-1",
            host_id="host-1",
            amount_nc=100.0,
            entry_type=LedgerEntryType.USAGE
        )

        assert entry.id is not None
        assert entry.session_id == "session-1"
        assert entry.amount_nc == 100.0
        assert entry.status == LedgerEntryStatus.PENDING

    @pytest.mark.asyncio
    async def test_settle_entry(self, ledger):
        """TC-060: 结算条目"""
        entry = await ledger.create_entry(
            session_id="session-1",
            client_id="client-1",
            host_id="host-1",
            amount_nc=100.0,
            entry_type=LedgerEntryType.USAGE
        )

        settled = await ledger.settle_entry(entry.id)

        assert settled.status == LedgerEntryStatus.SETTLED
        assert settled.settled_at is not None

    @pytest.mark.asyncio
    async def test_split_settlement(self, ledger):
        """TC-061: 分账结算"""
        entry = await ledger.create_entry(
            session_id="session-1",
            client_id="client-1",
            host_id="host-1",
            amount_nc=100.0,
            entry_type=LedgerEntryType.USAGE
        )

        settled = await ledger.split_settlement(entry.id)

        # 验证分账比例: 80/5/15
        assert settled.host_share_nc == 80.0
        assert settled.platform_share_nc == 5.0
        assert settled.risk_pool_share_nc == 15.0

    @pytest.mark.asyncio
    async def test_wal_persistence(self, ledger):
        """TC-061: WAL持久化"""
        entry = await ledger.create_entry(
            session_id="session-1",
            client_id="client-1",
            host_id="host-1",
            amount_nc=100.0,
            entry_type=LedgerEntryType.USAGE
        )

        # 验证WAL文件存在
        assert os.path.exists(ledger.wal.wal_file)

        # 读取WAL内容
        with open(ledger.wal.wal_file, 'r') as f:
            content = f.read()
            assert entry.id in content

    @pytest.mark.asyncio
    async def test_wal_replay(self, ledger):
        """TC-062: WAL重放恢复"""
        # 创建条目
        entry1 = await ledger.create_entry(
            session_id="session-1",
            client_id="client-1",
            host_id="host-1",
            amount_nc=100.0,
            entry_type=LedgerEntryType.USAGE
        )

        entry2 = await ledger.create_entry(
            session_id="session-2",
            client_id="client-2",
            host_id="host-2",
            amount_nc=200.0,
            entry_type=LedgerEntryType.USAGE
        )

        # 重放WAL
        replayed = ledger.wal.replay()

        assert len(replayed) == 2
        assert replayed[0].record_id == entry1.id
        assert replayed[1].record_id == entry2.id

    @pytest.mark.asyncio
    async def test_snapshot_and_recover(self, ledger):
        """TC-062: 快照和恢复"""
        # 创建条目
        entry = await ledger.create_entry(
            session_id="session-1",
            client_id="client-1",
            host_id="host-1",
            amount_nc=100.0,
            entry_type=LedgerEntryType.USAGE
        )

        # 创建快照
        snapshot = await ledger.create_snapshot()

        assert snapshot.sequence_number == 1
        assert entry.id in snapshot.data["entries"]

        # 清空ledger
        ledger._entries = {}

        # 从快照恢复
        await ledger.recover_from_snapshot(snapshot)

        assert entry.id in ledger._entries
        assert ledger._entries[entry.id].amount_nc == 100.0

    @pytest.mark.asyncio
    async def test_ledger_consistency(self, ledger):
        """TC-062: 账本一致性验证"""
        # 创建并结算多个条目
        for i in range(5):
            entry = await ledger.create_entry(
                session_id=f"session-{i}",
                client_id=f"client-{i}",
                host_id=f"host-{i}",
                amount_nc=100.0,
                entry_type=LedgerEntryType.USAGE
            )
            await ledger.split_settlement(entry.id)

        # 验证一致性
        is_consistent = await ledger.verify_consistency()

        assert is_consistent is True

    @pytest.mark.asyncio
    async def test_ledger_inconsistency_detection(self, ledger):
        """TC-062: 账本不一致检测"""
        entry = await ledger.create_entry(
            session_id="session-1",
            client_id="client-1",
            host_id="host-1",
            amount_nc=100.0,
            entry_type=LedgerEntryType.USAGE
        )

        # 手动修改分账金额导致不一致
        ledger._entries[entry.id].host_share_nc = 90.0  # 应该是80.0
        ledger._entries[entry.id].platform_share_nc = 10.0
        ledger._entries[entry.id].risk_pool_share_nc = 10.0

        # 验证一致性检测
        is_consistent = await ledger.verify_consistency()

        assert is_consistent is False
