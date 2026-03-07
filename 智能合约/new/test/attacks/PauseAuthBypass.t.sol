// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {OnchainForkBase, IEmergencyLite} from '../utils/OnchainForkBase.sol';

contract PauseAuthBypassTest is OnchainForkBase {
    function _pause(address diamond, address caller) internal returns (bool ok, bytes memory data) {
        vm.deal(caller, 1 ether);
        vm.prank(caller);
        (ok, data) = diamond.call(abi.encodeWithSelector(IEmergencyLite.emergencyPause.selector));
    }

    function _unpause(address diamond, address caller) internal returns (bool ok, bytes memory data) {
        vm.deal(caller, 1 ether);
        vm.prank(caller);
        (ok, data) = diamond.call(abi.encodeWithSelector(IEmergencyLite.emergencyUnpause.selector));
    }

    function test_fork_non_guardian_cannot_pause_or_unpause_on_a() public {
        (bool okPause, bytes memory errPause) = _pause(DIAMOND_A, RANDOM_ATTACKER);
        assertFalse(okPause, 'A random cannot pause');
        assertTrue(_revertSelector(errPause) == ERR_ACCESS_CONTROL, 'A pause must hit access control');

        (bool okUnpause, bytes memory errUnpause) = _unpause(DIAMOND_A, RANDOM_ATTACKER);
        assertFalse(okUnpause, 'A random cannot unpause');
        assertTrue(_revertSelector(errUnpause) == ERR_ACCESS_CONTROL, 'A unpause must hit access control');
    }

    function test_fork_non_guardian_cannot_pause_or_unpause_on_b() public {
        (bool okPause, bytes memory errPause) = _pause(DIAMOND_B, RANDOM_ATTACKER);
        assertFalse(okPause, 'B random cannot pause');
        assertTrue(_revertSelector(errPause) == ERR_ACCESS_CONTROL, 'B pause must hit access control');

        (bool okUnpause, bytes memory errUnpause) = _unpause(DIAMOND_B, RANDOM_ATTACKER);
        assertFalse(okUnpause, 'B random cannot unpause');
        assertTrue(_revertSelector(errUnpause) == ERR_ACCESS_CONTROL, 'B unpause must hit access control');
    }
}
