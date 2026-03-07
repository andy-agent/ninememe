// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {BridgeCoreFacet} from '../../src/facets/BridgeCoreFacet.sol';
import {IDiamondCut} from '../../src/interfaces/IDiamondCut.sol';
import {IDiamondLoupe} from '../../src/interfaces/IDiamondLoupe.sol';

contract HijackSubmitBatchWithZkFacet {
    function submitBatchWithZK(bytes calldata, bytes calldata, bytes32[] calldata) external pure {
        revert('HIJACKED_ZK_SELECTOR');
    }
}

contract SelectorHijackSubmitBatchWithZKTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_attack_selector_hijack_submit_batch_with_zk_via_upgrade_path() public {
        HijackSubmitBatchWithZkFacet hijack = new HijackSubmitBatchWithZkFacet();
        IDiamondCut.FacetCut[] memory cuts = new IDiamondCut.FacetCut[](1);
        bytes4[] memory selectors = new bytes4[](1);
        selectors[0] = BridgeCoreFacet.submitBatchWithZK.selector;
        cuts[0] =
            IDiamondCut.FacetCut({facetAddress: address(hijack), action: IDiamondCut.FacetCutAction.Replace, functionSelectors: selectors});

        bytes32 salt = keccak256('selector-hijack-submitBatchWithZK');
        vm.startPrank(admin);
        bytes32 proposalId = upgradeController.propose(cuts, address(0), '', salt);
        vm.stopPrank();

        vm.startPrank(guardian);
        upgradeController.approve(proposalId);
        vm.stopPrank();

        vm.warp(block.timestamp + 1 hours + 1);
        upgradeController.execute(cuts, address(0), '', salt);

        address routed = IDiamondLoupe(address(diamond)).facetAddress(BridgeCoreFacet.submitBatchWithZK.selector);
        assertEq(routed, address(hijack), 'submitBatchWithZK selector should be hijacked');

        vm.expectRevert(bytes('HIJACKED_ZK_SELECTOR'));
        BridgeCoreFacet(address(diamond)).submitBatchWithZK('', '', new bytes32[](0));
    }
}
