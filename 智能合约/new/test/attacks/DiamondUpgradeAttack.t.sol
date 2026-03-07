// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {BridgeCoreFacet} from '../../src/facets/BridgeCoreFacet.sol';
import {GovernanceFacet} from '../../src/facets/GovernanceFacet.sol';
import {IDiamondCut} from '../../src/interfaces/IDiamondCut.sol';

contract MaliciousBridgeFacet {
    function submitBatchWithZK(bytes calldata, bytes calldata, bytes32[] calldata) external pure {
        revert('MALICIOUS_FACET');
    }
}

contract DiamondUpgradeAttackTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_attack_non_admin_cannot_replace_core_selector() public {
        MaliciousBridgeFacet malicious = new MaliciousBridgeFacet();

        IDiamondCut.FacetCut[] memory cuts = new IDiamondCut.FacetCut[](1);
        bytes4[] memory selectors = new bytes4[](1);
        selectors[0] = BridgeCoreFacet.submitBatchWithZK.selector;
        cuts[0] = IDiamondCut.FacetCut({
            facetAddress: address(malicious),
            action: IDiamondCut.FacetCutAction.Replace,
            functionSelectors: selectors
        });

        vm.prank(address(0xDEAD));
        vm.expectRevert();
        IDiamondCut(address(diamond)).diamondCut(cuts, address(0), '');
    }

    function test_defense_admin_cannot_bypass_upgrade_controller() public {
        MaliciousBridgeFacet malicious = new MaliciousBridgeFacet();

        IDiamondCut.FacetCut[] memory cuts = new IDiamondCut.FacetCut[](1);
        bytes4[] memory selectors = new bytes4[](1);
        selectors[0] = BridgeCoreFacet.submitBatchWithZK.selector;
        cuts[0] = IDiamondCut.FacetCut({
            facetAddress: address(malicious),
            action: IDiamondCut.FacetCutAction.Add,
            functionSelectors: selectors
        });

        vm.startPrank(admin);
        vm.expectRevert();
        IDiamondCut(address(diamond)).diamondCut(cuts, address(0), '');
        vm.stopPrank();
    }

    function test_defense_timelock_multisig_gates_malicious_replace() public {
        MaliciousBridgeFacet malicious = new MaliciousBridgeFacet();

        IDiamondCut.FacetCut[] memory cuts = new IDiamondCut.FacetCut[](1);
        bytes4[] memory selectors = new bytes4[](1);
        selectors[0] = BridgeCoreFacet.submitBatchWithZK.selector;
        cuts[0] = IDiamondCut.FacetCut({
            facetAddress: address(malicious),
            action: IDiamondCut.FacetCutAction.Replace,
            functionSelectors: selectors
        });

        bytes32 salt = keccak256('malicious-replace');

        // Non-owner cannot propose governance upgrade.
        vm.startPrank(address(0xDEAD));
        vm.expectRevert();
        upgradeController.propose(cuts, address(0), '', salt);
        vm.stopPrank();

        // Owner can propose, but cannot execute before timelock and threshold.
        vm.startPrank(admin);
        bytes32 proposalId = upgradeController.propose(cuts, address(0), '', salt);
        vm.expectRevert();
        upgradeController.execute(cuts, address(0), '', salt);
        vm.stopPrank();

        // After delay, still blocked without 2/3 approvals.
        vm.warp(block.timestamp + 1 hours + 1);
        vm.startPrank(admin);
        vm.expectRevert();
        upgradeController.execute(cuts, address(0), '', salt);
        vm.stopPrank();

        // Second owner approves, then upgrade can execute.
        vm.startPrank(guardian);
        upgradeController.approve(proposalId);
        vm.stopPrank();

        upgradeController.execute(cuts, address(0), '', salt);
        vm.expectRevert(bytes('MALICIOUS_FACET'));
        BridgeCoreFacet(address(diamond)).submitBatchWithZK('', '', new bytes32[](0));
    }

    function test_defense_governance_init_cannot_run_twice() public {
        bytes[] memory pubkeys = new bytes[](5);
        for (uint256 i; i < 5; i++) {
            pubkeys[i] = abi.encodePacked(bytes32(uint256(i + 1)));
        }

        vm.startPrank(admin);
        vm.expectRevert();
        GovernanceFacet(address(diamond)).initCrossGov(
            admin,
            guardian,
            relayers,
            pubkeys,
            address(bls),
            address(zk),
            address(upgradeController),
            address(bridgeVault),
            address(treasuryVault)
        );
        vm.stopPrank();
    }
}
