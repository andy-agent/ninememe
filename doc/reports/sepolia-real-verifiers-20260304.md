# Sepolia Real Verifier Deployment Record (2026-03-04)

## Network
- Chain: Ethereum Sepolia (`11155111`)
- RPC: `https://eth-sepolia.g.alchemy.com/v2/iDTq_3IsaDspIOfbIMgdj`
- Deploy time (local): `2026-03-04T13:29:12.788+08:00`
- Broadcast file: `/Users/cnyirui/git/projects/coin-vpn/智能合约/new/broadcast/DeployRealVerifiers.s.sol/11155111/run-latest.json`

## Deployed Contracts
- `BLS_VERIFIER_ADDR`: `0x5967F8Fe4F16867BF081751Ccce19e6C13E308bb`
  - Deploy tx: `0x22371594cbcb0850e1ef6986e929e80da00f92cd60d1717875f9815f764471da`
  - Receipt: `status=1`, `block=10380473`, `gasUsed=350743`
  - Explorer: `https://sepolia.etherscan.io/address/0x5967F8Fe4F16867BF081751Ccce19e6C13E308bb`
- `ZK_VERIFIER_ADDR`: `0xa4A933d8e3399f06E27d9941c1B9051C2f346325`
  - Deploy tx: `0x418b43c3de8cc7c723ec329fd4cb796afba88a048fb61bf6effbc740813351b1`
  - Receipt: `status=1`, `block=10380473`, `gasUsed=305119`
  - Explorer: `https://sepolia.etherscan.io/address/0xa4A933d8e3399f06E27d9941c1B9051C2f346325`

## Runtime Read Checks
- `cast code(BLS_VERIFIER_ADDR)` returned non-empty bytecode.
- `cast code(ZK_VERIFIER_ADDR)` returned non-empty bytecode.
- `attester()` on `ZK_VERIFIER_ADDR`:
  - `0x56F7924e04C21ff2f076fA6513809B8979797a2D`

## Local Reuse Files
- Non-secret env:
  - `/Users/cnyirui/git/projects/coin-vpn/智能合约/new/.env.sepolia.verifiers`
- Local secret env (test-only):
  - `/Users/cnyirui/git/projects/coin-vpn/key/sepolia-test-keys.local.env`
