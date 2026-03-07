// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {GovernanceFacet} from '../../src/facets/GovernanceFacet.sol';
import {BridgeCoreFacet} from '../../src/facets/BridgeCoreFacet.sol';

contract VerifierConfigWeakValidationTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_attack_timelock_can_set_eoa_bls_verifier_and_break_submit() public {
        address eoaLikeVerifier = address(0x1234);

        vm.startPrank(address(upgradeController));
        GovernanceFacet(address(diamond)).setVerifiers(eoaLikeVerifier, address(zk));
        vm.stopPrank();

        bytes32 leaf = keccak256(abi.encodePacked(uint64(1), bytes32(uint256(1)), bytes32(uint256(2)), uint256(1 ether)));
        bytes32 root = _rootForLeafIndex0(leaf);

        bytes memory msgBytes = _buildBatchMessage(
            9091,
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

        // Risk evidence: no on-chain verifier type/codehash guard in governance setter.
        vm.expectRevert();
        BridgeCoreFacet(address(diamond)).submitBatch(msgBytes);
    }
}
