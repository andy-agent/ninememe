// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {OnchainForkBase} from '../utils/OnchainForkBase.sol';

contract DiamondCutAuthForkABTest is OnchainForkBase {
    function test_fork_selector_routes_for_ab() public {
        assertEq(_facet(DIAMOND_A, SEL_DIAMOND_CUT), 0xA10C769A7Ab3F22eC42AB88F4fFDC2B00bed42C2, 'A diamondCut route mismatch');
        assertEq(_facet(DIAMOND_B, SEL_DIAMOND_CUT), 0x6d1BAb9DeF71B97A53A0fB0Ecc74c6aC26E339B6, 'B diamondCut route mismatch');

        assertEq(_facet(DIAMOND_A, SEL_SUBMIT_BATCH_WITH_ZK), 0x114394d5Ab11054FF0f200C3f7C1c08d7ebC1Cf7, 'A submitBatchWithZK route mismatch');
        assertEq(_facet(DIAMOND_B, SEL_SUBMIT_BATCH_WITH_ZK), 0x10bd6c8031539a16dc4E5e8f25D7DF3e223a7f6E, 'B submitBatchWithZK route mismatch');

        assertEq(_facet(DIAMOND_A, SEL_SUBMIT_BATCH), 0x114394d5Ab11054FF0f200C3f7C1c08d7ebC1Cf7, 'A submitBatch route mismatch');
        assertEq(_facet(DIAMOND_B, SEL_SUBMIT_BATCH), 0x10bd6c8031539a16dc4E5e8f25D7DF3e223a7f6E, 'B submitBatch route mismatch');

        assertEq(_facet(DIAMOND_A, SEL_EMERGENCY_PAUSE), 0x6388A817fF9C8A6bfA0d87d083E1e56AEB501Fe4, 'A emergencyPause route mismatch');
        assertEq(_facet(DIAMOND_B, SEL_EMERGENCY_PAUSE), 0x254f50f3104947eE0108a10E5B2Ab1A3474EBA74, 'B emergencyPause route mismatch');

        assertEq(_facet(DIAMOND_A, SEL_EMERGENCY_UNPAUSE), 0x6388A817fF9C8A6bfA0d87d083E1e56AEB501Fe4, 'A emergencyUnpause route mismatch');
        assertEq(_facet(DIAMOND_B, SEL_EMERGENCY_UNPAUSE), 0x254f50f3104947eE0108a10E5B2Ab1A3474EBA74, 'B emergencyUnpause route mismatch');
    }

    function test_fork_diamond_cut_auth_matrix() public {
        (bool okAOwner,) = _diamondCutCall(DIAMOND_A, OWNER_A);
        assertTrue(okAOwner, 'A owner should pass empty diamondCut call');

        (bool okARandom, bytes memory errARandom) = _diamondCutCall(DIAMOND_A, RANDOM_ATTACKER);
        assertFalse(okARandom, 'A random attacker should not pass diamondCut');
        assertTrue(_revertSelector(errARandom) == ERR_ACCESS_CONTROL, 'A random should hit access control');

        (bool okBOwner, bytes memory errBOwner) = _diamondCutCall(DIAMOND_B, OWNER_B);
        assertFalse(okBOwner, 'B owner must be blocked by upgrade controller gate');
        assertTrue(_revertSelector(errBOwner) == ERR_NOT_UPGRADE_CONTROLLER, 'B owner should hit NotUpgradeController');

        (bool okBRandom, bytes memory errBRandom) = _diamondCutCall(DIAMOND_B, RANDOM_ATTACKER);
        assertFalse(okBRandom, 'B random attacker should not pass diamondCut');
        assertTrue(_revertSelector(errBRandom) == ERR_NOT_UPGRADE_CONTROLLER, 'B random should hit NotUpgradeController');
    }
}
