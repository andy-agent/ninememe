// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {BridgeCoreFacet} from '../../src/facets/BridgeCoreFacet.sol';

contract ReenterTreasuryReceiver {
    address public immutable treasuryVault;
    bool public attemptedReenter;
    bool public reenterSucceeded;

    constructor(address treasuryVault_) {
        treasuryVault = treasuryVault_;
    }

    function challenge(address bridge, uint32 sourceChain, uint64 batchNonce) external payable {
        BridgeCoreFacet(bridge).challengeBatch{value: msg.value}(sourceChain, batchNonce);
    }

    receive() external payable {
        attemptedReenter = true;
        (bool ok,) = treasuryVault.call(
            abi.encodeWithSignature(
                'withdraw(address,uint256,uint256)', payable(address(this)), uint256(1 ether), uint256(100_000)
            )
        );
        reenterSucceeded = ok;
    }
}

contract TreasuryReentrancyTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_attack_treasury_payout_reentrancy_is_blocked() public {
        uint32 sourceChain = 100;
        uint64 batchNonce = 9101;
        uint256 total = 1 ether;

        bytes32 leaf = keccak256(abi.encodePacked(uint64(1), bytes32(uint256(1)), bytes32(uint256(2)), total));
        bytes32 root = _rootForLeafIndex0(leaf);
        bytes memory msgBytes = _buildBatchMessage(
            batchNonce,
            sourceChain,
            uint32(block.chainid),
            bytes32(uint256(0xBEEF)),
            _recipientBytes32(address(bridgeVault)),
            total,
            root,
            uint64(block.timestamp),
            _validSignature(),
            _bitmap3of5()
        );
        BridgeCoreFacet(address(diamond)).submitBatch(msgBytes);

        ReenterTreasuryReceiver attacker = new ReenterTreasuryReceiver(address(treasuryVault));
        vm.deal(address(attacker), 20 ether);
        attacker.challenge{value: 10 ether}(address(diamond), sourceChain, batchNonce);

        vm.startPrank(guardian);
        BridgeCoreFacet(address(diamond)).resolveChallenge(sourceChain, batchNonce, false);
        vm.stopPrank();

        assertTrue(attacker.attemptedReenter(), 'receiver should attempt reentrancy on payout');
        assertFalse(attacker.reenterSucceeded(), 'treasury reentrancy attempt must fail');
    }
}
