// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {GovernanceFacet} from '../../src/facets/GovernanceFacet.sol';
import {BridgeCoreFacet} from '../../src/facets/BridgeCoreFacet.sol';
import {BridgeVault} from '../../src/vaults/BridgeVault.sol';
import {TreasuryVault} from '../../src/vaults/TreasuryVault.sol';

/// @notice Tests that governance config control-plane functions are timelock-gated.
contract GovernanceConfigTimelockTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_attack_admin_direct_setPeerChain_reverts() public {
        vm.startPrank(admin);
        vm.expectRevert(
            abi.encodeWithSelector(GovernanceFacet.OnlyUpgradeController.selector, admin, address(upgradeController))
        );
        GovernanceFacet(address(diamond)).setPeerChain(123, bytes32(uint256(0xABCD)));
        vm.stopPrank();
    }

    function test_attack_admin_direct_setVerifiers_reverts() public {
        vm.startPrank(admin);
        vm.expectRevert(
            abi.encodeWithSelector(GovernanceFacet.OnlyUpgradeController.selector, admin, address(upgradeController))
        );
        GovernanceFacet(address(diamond)).setVerifiers(address(0), address(0));
        vm.stopPrank();
    }

    function test_attack_random_direct_setVaults_reverts() public {
        address random = address(0xDEADBEEF);
        vm.startPrank(random);
        vm.expectRevert(
            abi.encodeWithSelector(GovernanceFacet.OnlyUpgradeController.selector, random, address(upgradeController))
        );
        GovernanceFacet(address(diamond)).setVaults(address(bridgeVault), address(treasuryVault));
        vm.stopPrank();
    }

    function test_defense_timelock_can_setPeerChain() public {
        vm.startPrank(address(upgradeController));
        GovernanceFacet(address(diamond)).setPeerChain(5001, bytes32(uint256(0x1234)));
        vm.stopPrank();
        assertEq(
            GovernanceFacet(address(diamond)).getPeerChain(5001), bytes32(uint256(0x1234)), 'peer chain not updated'
        );
    }

    function test_defense_timelock_can_setVaults() public {
        BridgeVault newBridgeVault = new BridgeVault(address(diamond));
        TreasuryVault newTreasuryVault = new TreasuryVault(address(diamond));

        vm.startPrank(address(upgradeController));
        GovernanceFacet(address(diamond)).setVaults(address(newBridgeVault), address(newTreasuryVault));
        vm.stopPrank();

        (address bridge, address treasury) = GovernanceFacet(address(diamond)).getVaults();
        assertEq(bridge, address(newBridgeVault), 'bridge vault not updated');
        assertEq(treasury, address(newTreasuryVault), 'treasury vault not updated');
    }

    function test_defense_timelock_can_setVerifiers_and_effective() public {
        vm.startPrank(address(upgradeController));
        GovernanceFacet(address(diamond)).setVerifiers(address(0), address(0));
        vm.stopPrank();

        bytes32 leaf = keccak256(abi.encodePacked(uint64(1), bytes32(uint256(1)), bytes32(uint256(2)), uint256(1 ether)));
        bytes32 root = _rootForLeafIndex0(leaf);
        bytes memory msgBytes = _buildBatchMessage(
            9901,
            100,
            uint32(block.chainid),
            bytes32(uint256(0xBEEF)),
            _recipientBytes32(address(bridgeVault)),
            1 ether,
            root,
            uint64(block.timestamp),
            _validSignature(),
            _bitmap3of5()
        );

        // BLS verifier is now zero, so submit should fail.
        vm.expectRevert();
        BridgeCoreFacet(address(diamond)).submitBatch(msgBytes);
    }
}
