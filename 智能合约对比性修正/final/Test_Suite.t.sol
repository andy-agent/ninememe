// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import "forge-std/Test.sol";
import {FinalContract} from "../src/Final_Contract.sol";

contract MaliciousReceiver {
    FinalContract public target;
    FinalContract.Message public message;
    bytes public payload;
    bool public entered;

    constructor(FinalContract _target) {
        target = _target;
    }

    function arm(FinalContract.Message calldata m, bytes calldata p) external {
        message = m;
        payload = p;
        entered = false;
    }

    receive() external payable {
        if (!entered) {
            entered = true;
            target.processMessage(message, payload);
        }
    }
}

contract FinalContractTest is Test {
    FinalContract internal c;
    address internal admin = address(0xA11CE);
    address internal guardian = address(0xB0B);

    function setUp() public {
        address[5] memory relayers = [
            address(0x101),
            address(0x102),
            address(0x103),
            address(0x104),
            address(0x105)
        ];
        address[] memory guardians = new address[](1);
        guardians[0] = guardian;

        vm.prank(admin);
        c = new FinalContract(admin, guardians, relayers, 3, 1, 101, 1 days);

        vm.deal(address(c), 100 ether);
    }

    function _validMessage(address recipient) internal pure returns (FinalContract.Message memory m) {
        m.batchId = 1;
        m.nonce = 1;
        m.sourceChain = 101;
        m.destChain = 1;
        m.timestamp = uint64(block.timestamp);
        m.payloadHash = keccak256(abi.encode(recipient));
        m.recipient = recipient;
        m.amount = 1 ether;
        m.signerBitmap = bytes5(0x0000000007);
    }

    function test_reentrancy_blocked() public {
        vm.startPrank(admin);
        c.proposeRoot{value: 10 ether}(1, keccak256("root"), 100 ether, bytes5(0x0000000007));
        vm.warp(block.timestamp + 4 hours + 1);
        c.finalizeRoot(1);
        vm.stopPrank();

        FinalContract.Message memory m = _validMessage(address(this));
        bytes memory payload = abi.encode(address(this));

        MaliciousReceiver attacker = new MaliciousReceiver(c);
        m.recipient = address(attacker);
        m.payloadHash = keccak256(payload);
        attacker.arm(m, payload);

        vm.expectRevert();
        c.processMessage(m, payload);
    }

    function test_replay_blocked_by_nonce() public {
        vm.startPrank(admin);
        c.proposeRoot{value: 10 ether}(1, keccak256("root"), 100 ether, bytes5(0x0000000007));
        vm.warp(block.timestamp + 4 hours + 1);
        c.finalizeRoot(1);
        vm.stopPrank();

        FinalContract.Message memory m = _validMessage(address(this));
        bytes memory payload = abi.encode(address(this));
        m.payloadHash = keccak256(payload);

        c.processMessage(m, payload);
        vm.expectRevert();
        c.processMessage(m, payload);
    }

    function test_only_admin_can_update_relayers() public {
        address[5] memory relayers = [
            address(0x201),
            address(0x202),
            address(0x203),
            address(0x204),
            address(0x205)
        ];

        vm.prank(address(0xDEAD));
        vm.expectRevert();
        c.updateRelayers(relayers, 3);
    }

    function test_guardian_can_pause_and_safe_mode() public {
        vm.prank(guardian);
        c.setCircuitBreaker(true, true);
        assertTrue(c.paused());
        assertTrue(c.safeMode());
    }

    function test_state_transition_cannot_finalize_before_window() public {
        vm.prank(admin);
        c.proposeRoot{value: 10 ether}(1, keccak256("root"), 100 ether, bytes5(0x0000000007));
        vm.expectRevert();
        c.finalizeRoot(1);
    }
}
