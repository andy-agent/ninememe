// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {IDiamondCut} from '../interfaces/IDiamondCut.sol';

/// @notice Timelock + multisig governance controller for Diamond upgrades.
/// @dev This contract is designed to be set as `upgradeController` in AppStorage.
contract UpgradeTimelockMultisig {
    error NotOwner(address caller);
    error ZeroAddress();
    error DuplicateOwner(address owner);
    error InvalidThreshold(uint256 threshold, uint256 ownerCount);
    error ProposalAlreadyExists(bytes32 proposalId);
    error ProposalNotFound(bytes32 proposalId);
    error ProposalAlreadyExecuted(bytes32 proposalId);
    error OwnerAlreadyApproved(bytes32 proposalId, address owner);
    error ProposalNotReady(bytes32 proposalId, uint64 eta, uint256 nowTs);
    error NotEnoughApprovals(bytes32 proposalId, uint256 got, uint256 need);
    error ProposalPayloadMismatch(bytes32 proposalId);

    event UpgradeProposed(
        bytes32 indexed proposalId, address indexed proposer, bytes32 cutsHash, address init, bytes32 calldataHash, uint64 eta
    );
    event UpgradeApproved(bytes32 indexed proposalId, address indexed approver, uint256 approvals);
    event UpgradeExecuted(bytes32 indexed proposalId, address indexed executor);

    struct Proposal {
        uint64 eta;
        uint32 approvals;
        bool executed;
        bytes32 cutsHash;
        address init;
        bytes32 calldataHash;
    }

    address public immutable diamond;
    uint64 public immutable minDelay;
    uint256 public immutable threshold;

    mapping(address => bool) public isOwner;
    mapping(bytes32 => Proposal) private proposals;
    mapping(bytes32 => mapping(address => bool)) private approvedBy;

    modifier onlyOwner() {
        if (!isOwner[msg.sender]) revert NotOwner(msg.sender);
        _;
    }

    constructor(address diamond_, address[] memory owners_, uint256 threshold_, uint64 minDelay_) {
        if (diamond_ == address(0)) revert ZeroAddress();
        uint256 ownerCount = owners_.length;
        if (ownerCount == 0) revert InvalidThreshold(threshold_, ownerCount);
        if (threshold_ == 0 || threshold_ > ownerCount) revert InvalidThreshold(threshold_, ownerCount);

        diamond = diamond_;
        threshold = threshold_;
        minDelay = minDelay_;

        for (uint256 i; i < ownerCount; i++) {
            address owner = owners_[i];
            if (owner == address(0)) revert ZeroAddress();
            if (isOwner[owner]) revert DuplicateOwner(owner);
            isOwner[owner] = true;
        }
    }

    function hashCuts(IDiamondCut.FacetCut[] calldata cuts) public pure returns (bytes32) {
        return keccak256(abi.encode(cuts));
    }

    function computeProposalId(bytes32 cutsHash, address init, bytes32 calldataHash, bytes32 salt)
        public
        view
        returns (bytes32)
    {
        return keccak256(
            abi.encodePacked('NN_UPGRADE_TIMELOCK_MSIG_V1', block.chainid, address(this), diamond, cutsHash, init, calldataHash, salt)
        );
    }

    function propose(IDiamondCut.FacetCut[] calldata cuts, address init, bytes calldata initCalldata, bytes32 salt)
        external
        onlyOwner
        returns (bytes32 proposalId)
    {
        bytes32 cutsHash = hashCuts(cuts);
        bytes32 calldataHash = keccak256(initCalldata);
        proposalId = computeProposalId(cutsHash, init, calldataHash, salt);

        Proposal storage p = proposals[proposalId];
        if (p.eta != 0) revert ProposalAlreadyExists(proposalId);

        p.eta = uint64(block.timestamp) + minDelay;
        p.approvals = 1;
        p.executed = false;
        p.cutsHash = cutsHash;
        p.init = init;
        p.calldataHash = calldataHash;

        approvedBy[proposalId][msg.sender] = true;

        emit UpgradeProposed(proposalId, msg.sender, cutsHash, init, calldataHash, p.eta);
        emit UpgradeApproved(proposalId, msg.sender, 1);
    }

    function approve(bytes32 proposalId) external onlyOwner {
        Proposal storage p = proposals[proposalId];
        if (p.eta == 0) revert ProposalNotFound(proposalId);
        if (p.executed) revert ProposalAlreadyExecuted(proposalId);
        if (approvedBy[proposalId][msg.sender]) revert OwnerAlreadyApproved(proposalId, msg.sender);

        approvedBy[proposalId][msg.sender] = true;
        p.approvals += 1;
        emit UpgradeApproved(proposalId, msg.sender, p.approvals);
    }

    function execute(IDiamondCut.FacetCut[] calldata cuts, address init, bytes calldata initCalldata, bytes32 salt)
        external
        returns (bytes32 proposalId)
    {
        bytes32 cutsHash = hashCuts(cuts);
        bytes32 calldataHash = keccak256(initCalldata);
        proposalId = computeProposalId(cutsHash, init, calldataHash, salt);

        Proposal storage p = proposals[proposalId];
        if (p.eta == 0) revert ProposalNotFound(proposalId);
        if (p.executed) revert ProposalAlreadyExecuted(proposalId);
        if (p.cutsHash != cutsHash || p.init != init || p.calldataHash != calldataHash) {
            revert ProposalPayloadMismatch(proposalId);
        }
        if (block.timestamp < p.eta) revert ProposalNotReady(proposalId, p.eta, block.timestamp);
        if (p.approvals < threshold) revert NotEnoughApprovals(proposalId, p.approvals, threshold);

        p.executed = true;
        IDiamondCut(diamond).diamondCut(cuts, init, initCalldata);
        emit UpgradeExecuted(proposalId, msg.sender);
    }

    function getProposal(bytes32 proposalId) external view returns (Proposal memory) {
        Proposal memory p = proposals[proposalId];
        if (p.eta == 0) revert ProposalNotFound(proposalId);
        return p;
    }

    function hasApproved(bytes32 proposalId, address owner) external view returns (bool) {
        return approvedBy[proposalId][owner];
    }
}
