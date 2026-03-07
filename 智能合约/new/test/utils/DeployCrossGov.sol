// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {TestBase} from './TestBase.sol';

import {Diamond} from '../../src/Diamond.sol';
import {DiamondCutFacet} from '../../src/facets/DiamondCutFacet.sol';
import {DiamondLoupeFacet} from '../../src/facets/DiamondLoupeFacet.sol';
import {OwnershipFacet} from '../../src/facets/OwnershipFacet.sol';
import {GovernanceFacet} from '../../src/facets/GovernanceFacet.sol';
import {EmergencyFacet} from '../../src/facets/EmergencyFacet.sol';
import {BridgeCoreFacet} from '../../src/facets/BridgeCoreFacet.sol';
import {UpgradeTimelockMultisig} from '../../src/governance/UpgradeTimelockMultisig.sol';

import {IDiamondCut} from '../../src/interfaces/IDiamondCut.sol';

import {BridgeVault} from '../../src/vaults/BridgeVault.sol';
import {TreasuryVault} from '../../src/vaults/TreasuryVault.sol';

import {MockBLSVerifier} from '../../src/verifiers/MockBLSVerifier.sol';
import {MockZKVerifier} from '../../src/verifiers/MockZKVerifier.sol';

/// @notice Deploy helper used by tests.
abstract contract DeployCrossGov is TestBase {
    address internal admin;
    address internal guardian;
    address[5] internal relayers;

    Diamond internal diamond;
    BridgeVault internal bridgeVault;
    TreasuryVault internal treasuryVault;
    MockBLSVerifier internal bls;
    MockZKVerifier internal zk;

    GovernanceFacet internal gov;
    BridgeCoreFacet internal bridge;
    EmergencyFacet internal emergency;
    UpgradeTimelockMultisig internal upgradeController;

    function _deploy() internal {
        admin = address(0xA11CE);
        guardian = address(0xB0B);
        relayers = [address(0x1001), address(0x1002), address(0x1003), address(0x1004), address(0x1005)];

        // Deploy diamond cut facet + diamond
        DiamondCutFacet cutFacet = new DiamondCutFacet();
        diamond = new Diamond(admin, address(cutFacet));

        // Deploy vaults with operator = diamond
        bridgeVault = new BridgeVault(address(diamond));
        treasuryVault = new TreasuryVault(address(diamond));

        // Deploy verifiers
        bls = new MockBLSVerifier();
        zk = new MockZKVerifier();

        // Deploy upgrade governance controller (2/3 multisig + timelock).
        address[] memory upgradeOwners = new address[](3);
        upgradeOwners[0] = admin;
        upgradeOwners[1] = guardian;
        upgradeOwners[2] = address(0xC0FFEE);
        upgradeController = new UpgradeTimelockMultisig(address(diamond), upgradeOwners, 2, 1 hours);

        // Deploy facets
        DiamondLoupeFacet loupe = new DiamondLoupeFacet();
        OwnershipFacet ownerFacet = new OwnershipFacet();
        gov = new GovernanceFacet();
        bridge = new BridgeCoreFacet();
        emergency = new EmergencyFacet();

        // Prepare diamond cut
        IDiamondCut.FacetCut[] memory cuts = new IDiamondCut.FacetCut[](5);

        // 1) Loupe
        cuts[0] = IDiamondCut.FacetCut({
            facetAddress: address(loupe),
            action: IDiamondCut.FacetCutAction.Add,
            functionSelectors: _selectorsLoupe()
        });
        // 2) Ownership
        cuts[1] = IDiamondCut.FacetCut({
            facetAddress: address(ownerFacet),
            action: IDiamondCut.FacetCutAction.Add,
            functionSelectors: _selectorsOwnership()
        });
        // 3) Governance
        cuts[2] = IDiamondCut.FacetCut({
            facetAddress: address(gov),
            action: IDiamondCut.FacetCutAction.Add,
            functionSelectors: _selectorsGovernance()
        });
        // 4) Emergency
        cuts[3] = IDiamondCut.FacetCut({
            facetAddress: address(emergency),
            action: IDiamondCut.FacetCutAction.Add,
            functionSelectors: _selectorsEmergency()
        });
        // 5) Bridge
        cuts[4] = IDiamondCut.FacetCut({
            facetAddress: address(bridge),
            action: IDiamondCut.FacetCutAction.Add,
            functionSelectors: _selectorsBridge()
        });

        // Build pubkeys array
        bytes[] memory pubkeys = new bytes[](5);
        for (uint256 i; i < 5; i++) {
            pubkeys[i] = abi.encodePacked(bytes32(uint256(i + 1))); // non-empty placeholder
        }

        bytes memory initCalldata = abi.encodeWithSelector(
            GovernanceFacet.initCrossGov.selector,
            admin,
            guardian,
            relayers,
            pubkeys,
            address(bls),
            address(zk),
            address(upgradeController),
            address(bridgeVault),
            address(treasuryVault)
        );

        // Execute cut + init as admin (diamond owner)
        vm.startPrank(admin);
        IDiamondCut(address(diamond)).diamondCut(cuts, address(gov), initCalldata);
        vm.stopPrank();

        // Fund and stake relayers
        for (uint256 i; i < 5; i++) {
            vm.deal(relayers[i], 200 ether);
            vm.startPrank(relayers[i]);
            GovernanceFacet(address(diamond)).stake{value: 50 ether}();
            vm.stopPrank();
        }

        // Fund bridge vault liquidity
        vm.deal(address(this), 1000 ether);
        (bool ok, ) = address(bridgeVault).call{value: 500 ether}('');
        require(ok, 'fund vault failed');
    }

    // --- selector helpers ---

    function _selectorsLoupe() internal pure returns (bytes4[] memory s) {
        s = new bytes4[](4);
        s[0] = DiamondLoupeFacet.facets.selector;
        s[1] = DiamondLoupeFacet.facetFunctionSelectors.selector;
        s[2] = DiamondLoupeFacet.facetAddresses.selector;
        s[3] = DiamondLoupeFacet.facetAddress.selector;
    }

    function _selectorsOwnership() internal pure returns (bytes4[] memory s) {
        s = new bytes4[](2);
        s[0] = OwnershipFacet.transferOwnership.selector;
        s[1] = OwnershipFacet.owner.selector;
    }

    function _selectorsGovernance() internal pure returns (bytes4[] memory s) {
        s = new bytes4[](18);
        s[0] = GovernanceFacet.initCrossGov.selector;
        s[1] = GovernanceFacet.hasRole.selector;
        s[2] = GovernanceFacet.getRoleAdmin.selector;
        s[3] = GovernanceFacet.grantRole.selector;
        s[4] = GovernanceFacet.revokeRole.selector;
        s[5] = GovernanceFacet.renounceRole.selector;
        s[6] = GovernanceFacet.setPeerChain.selector;
        s[7] = GovernanceFacet.getPeerChain.selector;
        s[8] = GovernanceFacet.setVerifiers.selector;
        s[9] = GovernanceFacet.setVaults.selector;
        s[10] = GovernanceFacet.setParams.selector;
        s[11] = GovernanceFacet.getParams.selector;
        s[12] = GovernanceFacet.getVaults.selector;
        s[13] = GovernanceFacet.getRelayers.selector;
        s[14] = GovernanceFacet.getStakeOf.selector;
        s[15] = GovernanceFacet.setRelayers.selector;
        s[16] = GovernanceFacet.stake.selector;
        s[17] = GovernanceFacet.getUpgradeController.selector;
    }

    function _selectorsEmergency() internal pure returns (bytes4[] memory s) {
        s = new bytes4[](3);
        s[0] = EmergencyFacet.paused.selector;
        s[1] = EmergencyFacet.emergencyPause.selector;
        s[2] = EmergencyFacet.emergencyUnpause.selector;
    }

    function _selectorsBridge() internal pure returns (bytes4[] memory s) {
        s = new bytes4[](11);
        s[0] = BridgeCoreFacet.submitBatch.selector;
        s[1] = BridgeCoreFacet.submitBatchWithZK.selector;
        s[2] = BridgeCoreFacet.challengeBatch.selector;
        s[3] = BridgeCoreFacet.resolveChallenge.selector;
        s[4] = BridgeCoreFacet.finalizeBatch.selector;
        s[5] = BridgeCoreFacet.claim.selector;
        s[6] = BridgeCoreFacet.getBatch.selector;
        s[7] = BridgeCoreFacet.computeBond.selector;
        s[8] = BridgeCoreFacet.getTotalObligation.selector;
        s[9] = BridgeCoreFacet.isLeafClaimed.selector;
        s[10] = BridgeCoreFacet.isNonceUsed.selector;
    }

    // --- message helpers ---

    function _emptyLeaf() internal pure returns (bytes32) {
        return keccak256('0');
    }

    function _zeroHash(uint256 depth) internal pure returns (bytes32 h) {
        // depth 0 => empty leaf; depth 1 => hash(empty, empty); ...
        h = _emptyLeaf();
        for (uint256 i = 0; i < depth; i++) {
            h = keccak256(abi.encodePacked(h, h));
        }
    }

    function _proofForIndex0() internal pure returns (bytes32[] memory proof) {
        proof = new bytes32[](10);
        for (uint256 i = 0; i < 10; i++) {
            proof[i] = _zeroHash(i);
        }
    }

    function _rootForLeafIndex0(bytes32 leaf) internal pure returns (bytes32 root) {
        bytes32 computed = leaf;
        for (uint256 i = 0; i < 10; i++) {
            computed = keccak256(abi.encodePacked(computed, _zeroHash(i)));
        }
        root = computed;
    }

    function _buildBatchMessage(
        uint64 batchNonce,
        uint32 sourceChain,
        uint32 destChain,
        bytes32 sender,
        bytes32 recipient,
        uint256 amount,
        bytes32 payloadHash,
        uint64 timestamp,
        bytes memory signature,
        bytes5 bitmap
    ) internal pure returns (bytes memory) {
        require(signature.length == 96, 'sig len');
        return abi.encodePacked(
            batchNonce,
            sourceChain,
            destChain,
            sender,
            recipient,
            amount,
            payloadHash,
            timestamp,
            signature,
            bitmap
        );
    }

    function _validSignature() internal pure returns (bytes memory sig) {
        sig = new bytes(96);
        sig[0] = 0x42;
        // rest zero
    }

    function _bitmap3of5() internal pure returns (bytes5) {
        // Use all five signers to avoid endian/layout ambiguity in packed-message decoding.
        return bytes5(0x0101010101);
    }

    function _recipientBytes32(address a) internal pure returns (bytes32) {
        return bytes32(uint256(uint160(a)));
    }

    function _buildZkPublicInputs(
        uint64 batchNonce,
        uint32 sourceChain,
        uint32 destChain,
        bytes32 sender,
        bytes32 recipient,
        uint256 amount,
        bytes32 payloadHash,
        uint64 timestamp
    ) internal view returns (bytes32[] memory inputs) {
        bytes32 digest = keccak256(
            abi.encodePacked(
                'NN_CROSSGOV_BATCH_V1',
                batchNonce,
                sourceChain,
                destChain,
                sender,
                recipient,
                amount,
                payloadHash,
                timestamp,
                address(diamond)
            )
        );
        bytes32 domain = keccak256(abi.encodePacked('NN_ZK_BATCH_V1', block.chainid, address(diamond)));

        inputs = new bytes32[](9);
        inputs[0] = domain;
        inputs[1] = digest;
        inputs[2] = payloadHash;
        inputs[3] = recipient;
        inputs[4] = bytes32(uint256(sourceChain));
        inputs[5] = bytes32(uint256(destChain));
        inputs[6] = bytes32(uint256(batchNonce));
        inputs[7] = bytes32(amount);
        inputs[8] = bytes32(uint256(timestamp));
    }
}
