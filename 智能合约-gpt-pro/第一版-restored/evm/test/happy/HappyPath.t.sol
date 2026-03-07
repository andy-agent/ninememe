// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import "forge-std/Test.sol";
import {Diamond} from "../../src/diamond/Diamond.sol";
import {DiamondCutFacet} from "../../src/diamond/facets/DiamondCutFacet.sol";
import {IDiamondCut} from "../../src/diamond/interfaces/IDiamondCut.sol";

import {BridgeCoreFacet} from "../../src/facets/BridgeCoreFacet.sol";
import {GovernanceFacet} from "../../src/facets/GovernanceFacet.sol";
import {EmergencyFacet} from "../../src/facets/EmergencyFacet.sol";

import {BridgeVault} from "../../src/vault/BridgeVault.sol";
import {MockBLSVerifier} from "../../src/verifiers/MockBLSVerifier.sol";
import {MockGroth16Verifier} from "../../src/verifiers/MockGroth16Verifier.sol";

import {LibMerkleProof} from "../../src/libraries/LibMerkleProof.sol";
import {LibMessageHash} from "../../src/libraries/LibMessageHash.sol";

contract HappyPathTest is Test {
    Diamond diamond;
    BridgeVault vault;
    MockBLSVerifier bls;
    MockGroth16Verifier groth;

    address owner = makeAddr("owner");
    address admin = makeAddr("admin");
    address guardian = makeAddr("guardian");

    address[5] relayers;
    bytes pubkeysPacked;

    function setUp() public {
        // deploy diamondCutFacet + diamond
        DiamondCutFacet cutFacet = new DiamondCutFacet();
        diamond = new Diamond(owner, address(cutFacet));

        // deploy facets
        BridgeCoreFacet bridgeFacet = new BridgeCoreFacet();
        GovernanceFacet govFacet = new GovernanceFacet();
        EmergencyFacet emFacet = new EmergencyFacet();

        // diamondCut add facets
        IDiamondCut.FacetCut[] memory cut = new IDiamondCut.FacetCut[](3);

        cut[0] = IDiamondCut.FacetCut({
            facetAddress: address(bridgeFacet),
            action: IDiamondCut.FacetCutAction.Add,
            functionSelectors: _selectorsBridge()
        });

        cut[1] = IDiamondCut.FacetCut({
            facetAddress: address(govFacet),
            action: IDiamondCut.FacetCutAction.Add,
            functionSelectors: _selectorsGov()
        });

        cut[2] = IDiamondCut.FacetCut({
            facetAddress: address(emFacet),
            action: IDiamondCut.FacetCutAction.Add,
            functionSelectors: _selectorsEmergency()
        });

        vm.prank(owner);
        IDiamondCut(address(diamond)).diamondCut(cut, address(0), "");

        // deploy verifiers + vault
        bls = new MockBLSVerifier();
        groth = new MockGroth16Verifier();
        vault = new BridgeVault(address(diamond));
        vm.deal(address(vault), 100 ether);

        // init governance
        for (uint8 i; i < 5; i++) {
            relayers[i] = makeAddr(string(abi.encodePacked("relayer", vm.toString(i))));
        }
        pubkeysPacked = new bytes(240); // dummy

        vm.prank(owner);
        GovernanceFacet(address(diamond)).init(
            admin,
            guardian,
            relayers,
            pubkeysPacked,
            address(bls),
            address(groth),
            address(vault),
            1,
            101
        );

        // stake relayer0
        vm.deal(relayers[0], 60 ether);
        vm.prank(relayers[0]);
        GovernanceFacet(address(diamond)).depositStake{value: 50 ether}();
    }

    function _selectorsBridge() internal pure returns (bytes4[] memory s) {
        s = new bytes4[](8);
        s[0] = BridgeCoreFacet.proposeSolanaRoot.selector;
        s[1] = BridgeCoreFacet.challengeProposal.selector;
        s[2] = BridgeCoreFacet.proveSolanaRootWithGroth16.selector;
        s[3] = BridgeCoreFacet.finalizeSolanaRoot.selector;
        s[4] = BridgeCoreFacet.resolveChallenge.selector;
        s[5] = BridgeCoreFacet.claim.selector;
        s[6] = BridgeCoreFacet.withdrawProtocolBalance.selector;
        s[7] = BridgeCoreFacet.bondRequired.selector;
    }

    function _selectorsGov() internal pure returns (bytes4[] memory s) {
        s = new bytes4[](8);
        s[0] = GovernanceFacet.init.selector;
        s[1] = GovernanceFacet.setRelayers.selector;
        s[2] = GovernanceFacet.setVerifiers.selector;
        s[3] = GovernanceFacet.setVault.selector;
        s[4] = GovernanceFacet.setParams.selector;
        s[5] = GovernanceFacet.depositStake.selector;
        s[6] = GovernanceFacet.requestUnstake.selector;
        s[7] = GovernanceFacet.withdrawStake.selector;
    }

    function _selectorsEmergency() internal pure returns (bytes4[] memory s) {
        s = new bytes4[](2);
        s[0] = EmergencyFacet.pause.selector;
        s[1] = EmergencyFacet.unpause.selector;
    }

    function test_happy_propose_finalize_claim() public {
        uint64 batchId = 1;

        // build a simple merkle root with 1 leaf at index 0 and all siblings=EMPTY
        uint64 nonce = 7;
        bytes32 sender32 = bytes32(uint256(0xBEEF));
        address recipient = makeAddr("recipient");
        uint256 amount = 1 ether;

        bytes32 recipient32 = bytes32(uint256(uint160(recipient)));
        bytes32 leaf = LibMerkleProof.leafHash(nonce, sender32, recipient32, amount);

        // proof: for index 0, all siblings are EMPTY
        bytes32[10] memory proof;
        for (uint8 i; i < 10; i++) proof[i] = LibMerkleProof.EMPTY_LEAF;

        // compute root by hashing up (left=leaf)
        bytes32 h = leaf;
        for (uint8 i; i < 10; i++) {
            h = keccak256(abi.encodePacked(h, proof[i]));
        }
        bytes32 root = h;

        // propose with mock signature: signature[0..32]=proposalHash
        bytes32 proposalHash = LibMessageHash.proposalHash(
            batchId, bytes32(uint256(1)), root, bytes32(uint256(2)), /*batchValue*/10 ether, /*setId*/1, /*version*/1
        );
        bytes memory sig = new bytes(96);
        assembly { mstore(add(sig, 32), proposalHash) } // first 32 bytes

        bytes5 bitmap = 0x0700000000; // bitmap[0] low bits: relayer0,1,2 signed (count=3)

        uint256 bond = BridgeCoreFacet(address(diamond)).bondRequired(10 ether);

        vm.deal(relayers[0], relayers[0].balance + bond);
        vm.prank(relayers[0]);
        BridgeCoreFacet(address(diamond)).proposeSolanaRoot{value: bond}(
            batchId, bytes32(uint256(1)), root, bytes32(uint256(2)), 10 ether, sig, bitmap
        );

        // warp past challenge window, finalize
        vm.warp(block.timestamp + 14401);
        BridgeCoreFacet(address(diamond)).finalizeSolanaRoot(batchId);

        // claim should payout
        uint256 balBefore = recipient.balance;
        BridgeCoreFacet(address(diamond)).claim(batchId, nonce, sender32, recipient, amount, proof, 0);
        assertEq(recipient.balance, balBefore + amount);
    }
}
