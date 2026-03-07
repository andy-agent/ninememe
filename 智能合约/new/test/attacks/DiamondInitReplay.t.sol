// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {EmergencyFacet} from '../../src/facets/EmergencyFacet.sol';
import {IDiamondCut} from '../../src/interfaces/IDiamondCut.sol';
import {LibAppStorage} from '../../src/libraries/LibAppStorage.sol';

contract ReplayableInitPayload {
    function setPaused(bool paused_) external {
        LibAppStorage.AppStorage storage s = LibAppStorage.appStorage();
        s.paused = paused_;
    }
}

contract DiamondInitReplayTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_attack_replay_same_timelock_upgrade_payload_reverts_after_first_execute() public {
        ReplayableInitPayload payload = new ReplayableInitPayload();
        IDiamondCut.FacetCut[] memory cuts = new IDiamondCut.FacetCut[](0);
        bytes memory initCalldata = abi.encodeWithSelector(ReplayableInitPayload.setPaused.selector, true);
        bytes32 salt = keccak256('diamond-init-replay');

        vm.startPrank(admin);
        bytes32 proposalId = upgradeController.propose(cuts, address(payload), initCalldata, salt);
        vm.stopPrank();

        vm.startPrank(guardian);
        upgradeController.approve(proposalId);
        vm.stopPrank();

        vm.warp(block.timestamp + 1 hours + 1);
        upgradeController.execute(cuts, address(payload), initCalldata, salt);
        assertTrue(EmergencyFacet(address(diamond)).paused(), 'first execute should apply init payload');

        vm.expectRevert();
        upgradeController.execute(cuts, address(payload), initCalldata, salt);
    }
}
