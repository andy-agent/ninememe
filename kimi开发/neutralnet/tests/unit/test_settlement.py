"""
Test Settlement - TC-070~071
"""

import pytest
from datetime import datetime, timedelta
from economic_plane.ledger.ledger import Ledger
from economic_plane.settlement.settlement import SettlementEngine, SplitConfig, SettlementPeriod
from control_plane.models import LedgerEntryType

class TestSettlement:
    """结算测试"""

    @pytest.fixture
    async def settlement_engine(self):
        """创建测试用结算引擎"""
        ledger = Ledger()
        config = SplitConfig(host_ratio=0.8, platform_ratio=0.05, risk_pool_ratio=0.15)
        engine = SettlementEngine(ledger, config)
        return engine

    @pytest.mark.asyncio
    async def test_settlement_creation(self, settlement_engine):
        """TC-070: 创建结算"""
        # 创建一些账本条目
        for i in range(3):
            await settlement_engine.ledger.create_entry(
                session_id=f"session-{i}",
                client_id="client-1",
                host_id=f"host-{i}",
                amount_nc=100.0,
                entry_type=LedgerEntryType.USAGE
            )

        period_start = datetime.utcnow() - timedelta(days=1)
        period_end = datetime.utcnow()

        result = await settlement_engine.run_settlement(period_start, period_end)

        assert result.settlement_id is not None
        assert result.total_amount_nc == 300.0
        assert result.status == "completed"

    @pytest.mark.asyncio
    async def test_split_calculation(self, settlement_engine):
        """TC-070: 分账计算"""
        # 创建条目
        await settlement_engine.ledger.create_entry(
            session_id="session-1",
            client_id="client-1",
            host_id="host-1",
            amount_nc=100.0,
            entry_type=LedgerEntryType.USAGE
        )

        period_start = datetime.utcnow() - timedelta(days=1)
        period_end = datetime.utcnow()

        result = await settlement_engine.run_settlement(period_start, period_end)

        # 验证分账: 80/5/15
        assert result.platform_revenue_nc == 5.0  # 100 * 0.05
        assert result.risk_pool_contribution_nc == 15.0  # 100 * 0.15

    @pytest.mark.asyncio
    async def test_host_payouts(self, settlement_engine):
        """TC-070: Host分账"""
        # 为不同host创建条目
        await settlement_engine.ledger.create_entry(
            session_id="session-1",
            client_id="client-1",
            host_id="host-1",
            amount_nc=100.0,
            entry_type=LedgerEntryType.USAGE
        )

        await settlement_engine.ledger.create_entry(
            session_id="session-2",
            client_id="client-1",
            host_id="host-2",
            amount_nc=200.0,
            entry_type=LedgerEntryType.USAGE
        )

        period_start = datetime.utcnow() - timedelta(days=1)
        period_end = datetime.utcnow()

        result = await settlement_engine.run_settlement(period_start, period_end)

        # 验证Host分账
        assert result.host_payouts["host-1"] == 80.0  # 100 * 0.8
        assert result.host_payouts["host-2"] == 160.0  # 200 * 0.8

    @pytest.mark.asyncio
    async def test_settlement_verification(self, settlement_engine):
        """TC-071: 结算验证"""
        # 创建条目
        await settlement_engine.ledger.create_entry(
            session_id="session-1",
            client_id="client-1",
            host_id="host-1",
            amount_nc=100.0,
            entry_type=LedgerEntryType.USAGE
        )

        period_start = datetime.utcnow() - timedelta(days=1)
        period_end = datetime.utcnow()

        result = await settlement_engine.run_settlement(period_start, period_end)

        # 验证结算一致性
        is_valid = await settlement_engine.verify_settlement(result.settlement_id)

        assert is_valid is True

    @pytest.mark.asyncio
    async def test_settlement_ledger_consistency(self, settlement_engine):
        """TC-071: 结算与会计账本一致性"""
        # 创建条目
        entry = await settlement_engine.ledger.create_entry(
            session_id="session-1",
            client_id="client-1",
            host_id="host-1",
            amount_nc=100.0,
            entry_type=LedgerEntryType.USAGE
        )

        period_start = datetime.utcnow() - timedelta(days=1)
        period_end = datetime.utcnow()

        await settlement_engine.run_settlement(period_start, period_end)

        # 验证条目已结算
        settled_entry = settlement_engine.ledger._entries[entry.id]
        from control_plane.models import LedgerEntryStatus
        assert settled_entry.status == LedgerEntryStatus.SETTLED
