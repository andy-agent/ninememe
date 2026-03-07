// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {OnchainForkBase, IUpgradeTimelockLite} from '../utils/OnchainForkBase.sol';
import {IDiamondCut} from '../../src/interfaces/IDiamondCut.sol';

contract TimelockUnauthorizedTest is OnchainForkBase {
    function test_fork_non_owner_cannot_propose_upgrade_on_b_controller() public {
        (bool okCtrl, bytes memory dataCtrl) = _callSelector(DIAMOND_B, SEL_GET_UPGRADE_CONTROLLER);
        assertTrue(okCtrl, 'B should expose upgrade controller');
        address controller = _decodeAddress(dataCtrl);
        assertTrue(controller != address(0), 'controller must be non-zero');

        IDiamondCut.FacetCut[] memory cuts = _emptyCuts();
        vm.deal(RANDOM_ATTACKER, 1 ether);
        vm.prank(RANDOM_ATTACKER);
        (bool ok, bytes memory err) = controller.call(
            abi.encodeWithSelector(IUpgradeTimelockLite.propose.selector, cuts, address(0), bytes(''), keccak256('unauthorized'))
        );

        assertFalse(ok, 'non-owner cannot propose upgrade');
        assertTrue(_revertSelector(err) == ERR_NOT_OWNER, 'timelock should revert with NotOwner');
    }
}
