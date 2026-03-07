// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Diamond} from '../src/Diamond.sol';
import {IDiamondCut} from '../src/interfaces/IDiamondCut.sol';
import {DiamondCutFacet} from '../src/facets/DiamondCutFacet.sol';
import {DiamondLoupeFacet} from '../src/facets/DiamondLoupeFacet.sol';
import {OwnershipFacet} from '../src/facets/OwnershipFacet.sol';
import {GovernanceFacet} from '../src/facets/GovernanceFacet.sol';
import {EmergencyFacet} from '../src/facets/EmergencyFacet.sol';
import {BridgeCoreFacet} from '../src/facets/BridgeCoreFacet.sol';
import {UpgradeTimelockMultisig} from '../src/governance/UpgradeTimelockMultisig.sol';
import {BridgeVault} from '../src/vaults/BridgeVault.sol';
import {TreasuryVault} from '../src/vaults/TreasuryVault.sol';
import {MockBLSVerifier} from '../src/verifiers/MockBLSVerifier.sol';
import {MockZKVerifier} from '../src/verifiers/MockZKVerifier.sol';
import {LibAppStorage} from '../src/libraries/LibAppStorage.sol';

interface Vm {
    function envUint(string calldata) external returns (uint256);
    function envAddress(string calldata) external returns (address);
    function addr(uint256 privateKey) external returns (address);
    function startBroadcast(uint256 privateKey) external;
    function stopBroadcast() external;
}

/// @notice Deploy CrossGov contracts and execute one nested happy-path flow on test chain.
/// @dev Run with:
/// forge script script/DeployAndNestedSmoke.s.sol:DeployAndNestedSmoke --rpc-url <RPC> --broadcast -vv
contract DeployAndNestedSmoke {
    Vm internal constant vm = Vm(address(uint160(uint256(keccak256('hevm cheat code')))));

    event DeploymentCompleted(
        address indexed diamond,
        address indexed bridgeVault,
        address indexed treasuryVault,
        address blsVerifier,
        address zkVerifier
    );

    event NestedSmokeCompleted(
        uint32 indexed sourceChain,
        uint64 indexed batchNonce,
        uint64 indexed transferNonce,
        address recipient,
        uint256 claimedAmount
    );

    function run() external {
        uint256 deployerPk = vm.envUint('DEPLOYER_PK');
        uint256[5] memory relayerPks = [
            vm.envUint('RELAYER_PK_0'),
            vm.envUint('RELAYER_PK_1'),
            vm.envUint('RELAYER_PK_2'),
            vm.envUint('RELAYER_PK_3'),
            vm.envUint('RELAYER_PK_4')
        ];

        address admin = vmAddr(deployerPk);
        address[5] memory relayers = [
            vmAddr(relayerPks[0]),
            vmAddr(relayerPks[1]),
            vmAddr(relayerPks[2]),
            vmAddr(relayerPks[3]),
            vmAddr(relayerPks[4])
        ];
        address guardian = relayers[0];
        if (guardian == admin) guardian = relayers[1];
        require(guardian != admin, 'guardian==admin');
        bool isLocalChain = block.chainid == 31337;

        vm.startBroadcast(deployerPk);

        DiamondCutFacet cutFacet = new DiamondCutFacet();
        Diamond diamond = new Diamond(admin, address(cutFacet));

        BridgeVault bridgeVault = new BridgeVault(address(diamond));
        TreasuryVault treasuryVault = new TreasuryVault(address(diamond));

        address blsVerifier;
        address zkVerifier;
        if (isLocalChain) {
            MockBLSVerifier bls = new MockBLSVerifier();
            MockZKVerifier zk = new MockZKVerifier();
            blsVerifier = address(bls);
            zkVerifier = address(zk);
        } else {
            blsVerifier = vm.envAddress('BLS_VERIFIER_ADDR');
            zkVerifier = vm.envAddress('ZK_VERIFIER_ADDR');
            require(blsVerifier != address(0) && zkVerifier != address(0), 'real verifier env missing');
        }

        address[] memory upgradeOwners = new address[](3);
        upgradeOwners[0] = admin;
        upgradeOwners[1] = guardian;
        upgradeOwners[2] = relayers[0];
        if (upgradeOwners[2] == admin || upgradeOwners[2] == guardian) {
            upgradeOwners[2] = relayers[1];
        }
        require(upgradeOwners[2] != admin && upgradeOwners[2] != guardian, 'duplicate upgrade owners');
        UpgradeTimelockMultisig upgradeController = new UpgradeTimelockMultisig(address(diamond), upgradeOwners, 2, 60);

        DiamondLoupeFacet loupe = new DiamondLoupeFacet();
        OwnershipFacet ownerFacet = new OwnershipFacet();
        GovernanceFacet gov = new GovernanceFacet();
        BridgeCoreFacet bridge = new BridgeCoreFacet();
        EmergencyFacet emergency = new EmergencyFacet();

        IDiamondCut.FacetCut[] memory cuts = new IDiamondCut.FacetCut[](5);
        cuts[0] = IDiamondCut.FacetCut({
            facetAddress: address(loupe),
            action: IDiamondCut.FacetCutAction.Add,
            functionSelectors: selectorsLoupe()
        });
        cuts[1] = IDiamondCut.FacetCut({
            facetAddress: address(ownerFacet),
            action: IDiamondCut.FacetCutAction.Add,
            functionSelectors: selectorsOwnership()
        });
        cuts[2] = IDiamondCut.FacetCut({
            facetAddress: address(gov),
            action: IDiamondCut.FacetCutAction.Add,
            functionSelectors: selectorsGovernance()
        });
        cuts[3] = IDiamondCut.FacetCut({
            facetAddress: address(emergency),
            action: IDiamondCut.FacetCutAction.Add,
            functionSelectors: selectorsEmergency()
        });
        cuts[4] = IDiamondCut.FacetCut({
            facetAddress: address(bridge),
            action: IDiamondCut.FacetCutAction.Add,
            functionSelectors: selectorsBridge()
        });

        bytes[] memory pubkeys = new bytes[](5);
        for (uint256 i; i < 5; i++) {
            pubkeys[i] = abi.encodePacked(bytes32(uint256(i + 1)));
        }

        bytes memory initCalldata = abi.encodeWithSelector(
            GovernanceFacet.initCrossGov.selector,
            admin,
            guardian,
            relayers,
            pubkeys,
            blsVerifier,
            zkVerifier,
            address(upgradeController),
            address(bridgeVault),
            address(treasuryVault)
        );

        IDiamondCut(address(diamond)).diamondCut(cuts, address(gov), initCalldata);
        // Use low-friction params on public testnets to avoid requiring large stake capital.
        GovernanceFacet(address(diamond)).setParams(3, 60, 600, isLocalChain ? 50 ether : 0);

        // Fund vault liquidity for claims.
        uint256 vaultFunding = isLocalChain ? 500 ether : 0.02 ether;
        (bool funded, ) = address(bridgeVault).call{value: vaultFunding}('');
        require(funded, 'bridgeVault funding failed');

        vm.stopBroadcast();

        if (isLocalChain) {
            for (uint256 i; i < 5; i++) {
                vm.startBroadcast(relayerPks[i]);
                GovernanceFacet(address(diamond)).stake{value: 50 ether}();
                vm.stopBroadcast();
            }
        }

        vm.startBroadcast(deployerPk);
        emit DeploymentCompleted(address(diamond), address(bridgeVault), address(treasuryVault), blsVerifier, zkVerifier);

        // Full nested smoke is deterministic with local mock verifiers.
        // On public testnets, this script deploys and configures contracts only.
        if (isLocalChain) {
            uint64 transferNonce = 1;
            bytes32 senderLeaf = bytes32(uint256(uint160(address(0x2222))));
            bytes32 recipientLeaf = bytes32(uint256(uint160(address(0x3333))));
            uint256 amount = 1 ether;
            bytes32 leaf = keccak256(abi.encodePacked(transferNonce, senderLeaf, recipientLeaf, amount));
            bytes32 root = rootForLeafIndex0(leaf);
            bytes32[] memory proof = proofForIndex0();

            uint64 batchNonce = 42;
            uint32 sourceChain = 100;
            uint32 destChain = uint32(block.chainid);
            bytes32 batchSender = bytes32(uint256(0xBEEF));
            bytes32 batchRecipient = bytes32(uint256(uint160(address(bridgeVault))));
            uint64 ts = uint64(block.timestamp);

            bytes memory msgBytes =
                buildBatchMessage(batchNonce, sourceChain, destChain, batchSender, batchRecipient, amount, root, ts);
            bytes memory zkProof = hex'99';
            bytes32[] memory publicInputs = buildZkPublicInputs(
                address(diamond), batchNonce, sourceChain, destChain, batchSender, batchRecipient, amount, root, ts
            );

            BridgeCoreFacet(address(diamond)).submitBatchWithZK(msgBytes, zkProof, publicInputs);

            uint256 balBefore = address(0x3333).balance;
            BridgeCoreFacet(address(diamond)).claim(
                sourceChain, batchNonce, transferNonce, senderLeaf, recipientLeaf, amount, proof, 0
            );
            require(address(0x3333).balance == balBefore + amount, 'claim failed');

            LibAppStorage.Batch memory b = BridgeCoreFacet(address(diamond)).getBatch(sourceChain, batchNonce);
            require(uint8(b.status) == uint8(LibAppStorage.BatchStatus.Finalized), 'batch not finalized');
            require(b.claimedTotal == amount, 'claimedTotal mismatch');
            require(BridgeCoreFacet(address(diamond)).getTotalObligation() == 0, 'obligation not cleared');

            emit NestedSmokeCompleted(sourceChain, batchNonce, transferNonce, address(0x3333), amount);
        }
        vm.stopBroadcast();
    }

    function vmAddr(uint256 privateKey) internal returns (address) {
        return vm.addr(privateKey);
    }

    function selectorsLoupe() internal pure returns (bytes4[] memory s) {
        s = new bytes4[](4);
        s[0] = DiamondLoupeFacet.facets.selector;
        s[1] = DiamondLoupeFacet.facetFunctionSelectors.selector;
        s[2] = DiamondLoupeFacet.facetAddresses.selector;
        s[3] = DiamondLoupeFacet.facetAddress.selector;
    }

    function selectorsOwnership() internal pure returns (bytes4[] memory s) {
        s = new bytes4[](2);
        s[0] = OwnershipFacet.transferOwnership.selector;
        s[1] = OwnershipFacet.owner.selector;
    }

    function selectorsGovernance() internal pure returns (bytes4[] memory s) {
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

    function selectorsEmergency() internal pure returns (bytes4[] memory s) {
        s = new bytes4[](3);
        s[0] = EmergencyFacet.paused.selector;
        s[1] = EmergencyFacet.emergencyPause.selector;
        s[2] = EmergencyFacet.emergencyUnpause.selector;
    }

    function selectorsBridge() internal pure returns (bytes4[] memory s) {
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

    function buildBatchMessage(
        uint64 batchNonce,
        uint32 sourceChain,
        uint32 destChain,
        bytes32 sender,
        bytes32 recipient,
        uint256 amount,
        bytes32 payloadHash,
        uint64 timestamp
    ) internal pure returns (bytes memory) {
        bytes memory signature = new bytes(96);
        signature[0] = 0x42;
        bytes5 bitmap = bytes5(0x0101010101);
        return abi.encodePacked(batchNonce, sourceChain, destChain, sender, recipient, amount, payloadHash, timestamp, signature, bitmap);
    }

    function emptyLeaf() internal pure returns (bytes32) {
        return keccak256('0');
    }

    function zeroHash(uint256 depth) internal pure returns (bytes32 h) {
        h = emptyLeaf();
        for (uint256 i = 0; i < depth; i++) {
            h = keccak256(abi.encodePacked(h, h));
        }
    }

    function proofForIndex0() internal pure returns (bytes32[] memory proof) {
        proof = new bytes32[](10);
        for (uint256 i = 0; i < 10; i++) {
            proof[i] = zeroHash(i);
        }
    }

    function rootForLeafIndex0(bytes32 leaf) internal pure returns (bytes32 root) {
        bytes32 computed = leaf;
        for (uint256 i = 0; i < 10; i++) {
            computed = keccak256(abi.encodePacked(computed, zeroHash(i)));
        }
        root = computed;
    }

    function buildZkPublicInputs(
        address diamond,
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
                diamond
            )
        );
        bytes32 domain = keccak256(abi.encodePacked('NN_ZK_BATCH_V1', block.chainid, diamond));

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
