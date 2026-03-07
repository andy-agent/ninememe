// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {BridgeCoreFacet} from '../../src/facets/BridgeCoreFacet.sol';
import {GovernanceFacet} from '../../src/facets/GovernanceFacet.sol';
import {IBridgeVault} from '../../src/interfaces/IBridgeVault.sol';

contract FakeTokenLikeVault is IBridgeVault {
    address public override operator;

    constructor(address operator_) {
        operator = operator_;
    }

    modifier onlyOperator() {
        require(msg.sender == operator, 'ONLY_OPERATOR');
        _;
    }

    function setOperator(address newOperator) external override onlyOperator {
        operator = newOperator;
    }

    function deposit(address) external payable override onlyOperator {}

    function withdraw(address payable, uint256, uint256) external override onlyOperator returns (bool success) {
        return false; // intentionally incompatible payout semantics
    }

    receive() external payable {}
}

contract MaliciousTokenCompatibilityTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_attack_malicious_token_like_vault_causes_claim_dos_when_misconfigured() public {
        FakeTokenLikeVault fakeVault = new FakeTokenLikeVault(address(diamond));
        vm.deal(address(fakeVault), 10 ether);

        vm.startPrank(address(upgradeController));
        GovernanceFacet(address(diamond)).setVaults(address(fakeVault), address(treasuryVault));
        vm.stopPrank();

        uint32 sourceChain = 100;
        uint64 batchNonce = 9201;
        uint64 transferNonce = 1;
        uint256 amount = 1 ether;
        bytes32 senderLeaf = bytes32(uint256(uint160(address(0x2222))));
        bytes32 recipientLeaf = _recipientBytes32(address(0x3333));
        bytes32 leaf = keccak256(abi.encodePacked(transferNonce, senderLeaf, recipientLeaf, amount));
        bytes32 root = _rootForLeafIndex0(leaf);

        bytes memory msgBytes = _buildBatchMessage(
            batchNonce,
            sourceChain,
            uint32(block.chainid),
            bytes32(uint256(0xBEEF)),
            _recipientBytes32(address(fakeVault)),
            amount,
            root,
            uint64(block.timestamp),
            _validSignature(),
            _bitmap3of5()
        );

        BridgeCoreFacet(address(diamond)).submitBatch(msgBytes);
        vm.warp(block.timestamp + 14400 + 1);
        BridgeCoreFacet(address(diamond)).finalizeBatch(sourceChain, batchNonce);

        vm.expectRevert(bytes('withdraw failed'));
        BridgeCoreFacet(address(diamond)).claim(
            sourceChain, batchNonce, transferNonce, senderLeaf, recipientLeaf, amount, _proofForIndex0(), 0
        );
    }
}
