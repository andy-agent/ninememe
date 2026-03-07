// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {ReconBase} from './ReconBase.s.sol';

interface IAttesterProbe {
    function attester() external view returns (address);
}

contract ReconVerifiers is ReconBase {
    event VerifierProbe(string tag, address indexed verifier, uint256 codeSize, address attester);

    function run() external {
        address bls = vm.envAddress('BLS_VERIFIER_ADDR');
        address zk = vm.envAddress('ZK_VERIFIER_ADDR');

        emit VerifierProbe('BLS', bls, bls.code.length, address(0));

        address att = address(0);
        (bool ok, bytes memory data) = zk.staticcall(abi.encodeWithSelector(IAttesterProbe.attester.selector));
        if (ok && data.length == 32) {
            att = abi.decode(data, (address));
        }
        emit VerifierProbe('ZK', zk, zk.code.length, att);
    }
}
