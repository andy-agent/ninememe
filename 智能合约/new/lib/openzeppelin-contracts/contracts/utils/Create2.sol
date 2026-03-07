// SPDX-License-Identifier: MIT
// OpenZeppelin Contracts (last updated v4.9.3) (utils/Create2.sol)
// NOTE: This is a minimal subset vendored for this repo.

pragma solidity ^0.8.19;

library Create2 {
    function deploy(uint256 amount, bytes32 salt, bytes memory bytecode) internal returns (address addr) {
        require(address(this).balance >= amount, 'Create2: insufficient balance');
        require(bytecode.length != 0, 'Create2: bytecode length is zero');
        assembly {
            addr := create2(amount, add(bytecode, 0x20), mload(bytecode), salt)
        }
        require(addr != address(0), 'Create2: Failed on deploy');
    }

    function computeAddress(bytes32 salt, bytes32 bytecodeHash, address deployer) internal pure returns (address) {
        return address(uint160(uint256(keccak256(abi.encodePacked(bytes1(0xff), deployer, salt, bytecodeHash)))));
    }

    function computeAddress(bytes32 salt, bytes32 bytecodeHash) internal view returns (address) {
        return computeAddress(salt, bytecodeHash, address(this));
    }
}
