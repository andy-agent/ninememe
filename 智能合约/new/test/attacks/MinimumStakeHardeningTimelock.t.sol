// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployCrossGov} from '../utils/DeployCrossGov.sol';
import {OnchainForkBase, IUpgradeTimelockLite} from '../utils/OnchainForkBase.sol';
import {IDiamondCut} from '../../src/interfaces/IDiamondCut.sol';
import {GovernanceFacet} from '../../src/facets/GovernanceFacet.sol';
import {MinimumStakeHardeningInit} from '../../src/upgrade/MinimumStakeHardeningInit.sol';

interface IGovernanceParamsLite {
    function getParams() external view returns (uint8 threshold, uint64 challengeWindow, uint64 forcedInclusionDelay, uint256 minimumStake);
}

contract MinimumStakeHardeningTimelockLocalTest is DeployCrossGov {
    function setUp() public {
        _deploy();
    }

    function test_attack_direct_call_to_init_contract_reverts() public {
        MinimumStakeHardeningInit initContract = new MinimumStakeHardeningInit();

        vm.expectRevert(
            abi.encodeWithSelector(
                MinimumStakeHardeningInit.UnexpectedDiamond.selector, address(initContract), address(diamond)
            )
        );
        initContract.hardenMinimumStake(3, 14400, 600, 50 ether, 75 ether, address(upgradeController), address(diamond));
    }

    function test_defense_timelock_can_harden_minimum_stake_via_zero_cut_init() public {
        MinimumStakeHardeningInit initContract = new MinimumStakeHardeningInit();
        IDiamondCut.FacetCut[] memory cuts = new IDiamondCut.FacetCut[](0);
        bytes32 salt = keccak256('minimum-stake-hardening-local');

        (uint8 threshold, uint64 challengeWindow, uint64 forcedInclusionDelay, uint256 minimumStake) =
            GovernanceFacet(address(diamond)).getParams();
        assertEq(minimumStake, 50 ether, 'unexpected initial local minimumStake');

        bytes memory initCalldata = abi.encodeWithSelector(
            MinimumStakeHardeningInit.hardenMinimumStake.selector,
            threshold,
            challengeWindow,
            forcedInclusionDelay,
            minimumStake,
            75 ether,
            address(upgradeController),
            address(diamond)
        );

        vm.prank(admin);
        bytes32 proposalId = upgradeController.propose(cuts, address(initContract), initCalldata, salt);

        vm.prank(guardian);
        upgradeController.approve(proposalId);

        vm.warp(block.timestamp + 1 hours + 1);
        upgradeController.execute(cuts, address(initContract), initCalldata, salt);

        (,,, uint256 hardenedMinimumStake) = GovernanceFacet(address(diamond)).getParams();
        assertEq(hardenedMinimumStake, 75 ether, 'timelock hardening did not update minimumStake');
    }
}

contract MinimumStakeHardeningTimelockForkBTest is OnchainForkBase {
    address internal constant TIMELOCK_B = 0xCC2a9005BeDcCA59D52cf2D01623a718DB1135aB;
    address internal constant OWNER_B_1 = 0xFa35743A97d60352a8d52db8e142fC5eD1E8C73e;

    function test_fork_b_timelock_can_harden_minimum_stake_via_zero_cut_init() public {
        if (DIAMOND_B.code.length == 0 || TIMELOCK_B.code.length == 0) {
            return;
        }

        MinimumStakeHardeningInit initContract = new MinimumStakeHardeningInit();
        IDiamondCut.FacetCut[] memory cuts = _emptyCuts();

        (uint8 threshold, uint64 challengeWindow, uint64 forcedInclusionDelay, uint256 minimumStake) =
            IGovernanceParamsLite(DIAMOND_B).getParams();
        assertEq(threshold, 3, 'unexpected B threshold');
        assertEq(challengeWindow, 60, 'unexpected B challengeWindow');
        assertEq(forcedInclusionDelay, 600, 'unexpected B forced delay');
        assertEq(minimumStake, 0, 'B minimumStake should still be zero before hardening');

        bytes memory initCalldata = abi.encodeWithSelector(
            MinimumStakeHardeningInit.hardenMinimumStake.selector,
            threshold,
            challengeWindow,
            forcedInclusionDelay,
            minimumStake,
            50 ether,
            TIMELOCK_B,
            DIAMOND_B
        );
        bytes32 salt = keccak256('minimum-stake-hardening-fork-b');

        vm.prank(OWNER_B);
        bytes32 proposalId =
            IUpgradeTimelockLite(TIMELOCK_B).propose(cuts, address(initContract), initCalldata, salt);

        vm.prank(OWNER_B_1);
        IUpgradeTimelockLite(TIMELOCK_B).approve(proposalId);

        vm.warp(block.timestamp + 61);

        vm.prank(RANDOM_ATTACKER);
        IUpgradeTimelockLite(TIMELOCK_B).execute(cuts, address(initContract), initCalldata, salt);

        (,,, uint256 hardenedMinimumStake) = IGovernanceParamsLite(DIAMOND_B).getParams();
        assertEq(hardenedMinimumStake, 50 ether, 'fork B hardening path failed');
    }
}
