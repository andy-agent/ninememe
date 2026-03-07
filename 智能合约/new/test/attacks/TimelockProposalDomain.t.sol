// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {UpgradeTimelockMultisig} from '../../src/governance/UpgradeTimelockMultisig.sol';
import {IDiamondCut} from '../../src/interfaces/IDiamondCut.sol';

contract TimelockProposalDomainTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_defense_proposal_id_is_domain_separated_by_salt_and_controller_address() public {
        IDiamondCut.FacetCut[] memory cuts = new IDiamondCut.FacetCut[](0);
        bytes32 cutsHash = upgradeController.hashCuts(cuts);
        bytes32 calldataHash = keccak256('');

        bytes32 proposalSaltA = keccak256('domain-A');
        bytes32 proposalSaltB = keccak256('domain-B');

        bytes32 idA = upgradeController.computeProposalId(cutsHash, address(0), calldataHash, proposalSaltA);
        bytes32 idB = upgradeController.computeProposalId(cutsHash, address(0), calldataHash, proposalSaltB);
        assertTrue(idA != idB, 'proposal id must depend on salt');

        address[] memory owners = new address[](3);
        owners[0] = admin;
        owners[1] = guardian;
        owners[2] = address(0xC0FFEE);
        UpgradeTimelockMultisig second = new UpgradeTimelockMultisig(address(diamond), owners, 2, 1 hours);

        bytes32 idSecond = second.computeProposalId(cutsHash, address(0), calldataHash, proposalSaltA);
        assertTrue(idA != idSecond, 'proposal id must depend on controller contract domain');
    }
}
