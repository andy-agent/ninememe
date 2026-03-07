# B MinimumStake Hardening Commands

- chainId: 11155111
- current minimumStake: 0
- target minimumStake: 50000000000000000000
- timelock threshold/minDelay: 2/60

## Commands
1. forge create /Users/cnyirui/git/projects/coin-vpn/智能合约/new/src/upgrade/MinimumStakeHardeningInit.sol:MinimumStakeHardeningInit --rpc-url "$TESTNET_RPC_URL" --private-key "${INIT_DEPLOYER_PK:?}"
2. cast send 0xCC2a9005BeDcCA59D52cf2D01623a718DB1135aB "propose((address,uint8,bytes4[])[],address,bytes,bytes32)" "[]" <DEPLOYED_INIT_ADDRESS> __DEPLOY_INIT_AND_REPLACE_ME__ 0x6d696e696d756d2d7374616b652d68617264656e696e672d763100000000000000 --rpc-url "$TESTNET_RPC_URL" --private-key "${OWNER0_PK:?}"
3. rerun package with --init-address <deployed_init> to derive proposalId
4. wait at least 60 seconds
5. cast send 0xCC2a9005BeDcCA59D52cf2D01623a718DB1135aB "execute((address,uint8,bytes4[])[],address,bytes,bytes32)" "[]" <DEPLOYED_INIT_ADDRESS> __DEPLOY_INIT_AND_REPLACE_ME__ 0x6d696e696d756d2d7374616b652d68617264656e696e672d763100000000000000 --rpc-url "$TESTNET_RPC_URL" --private-key "${EXECUTOR_PK:?}"
6. cast call 0xa65bb1b4de17f1abafd67cadf298809f6c05fcb7 "getParams()(uint8,uint64,uint64,uint256)" --rpc-url "$TESTNET_RPC_URL"
