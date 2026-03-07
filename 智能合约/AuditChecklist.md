# Audit Checklist

## A. 架构与升级
- [x] EVM 使用 Diamond 模式，功能分面清晰。
- [x] 逻辑分面无状态变量，统一 AppStorage。
- [x] 升级入口受 ADMIN 角色控制。
- [ ] 增加 Timelock + Guardian veto（下一阶段）。

## B. 消息与加密校验
- [x] 跨链消息长度强校验（253 bytes）。
- [x] 大端字节读取一致。
- [x] payload hash 校验。
- [ ] BLS12-381 真正验签（当前为位图阈值+接口预留）。
- [ ] Groth16 真正链上验证（当前为 stub）。

## C. 安全清单逐项
- [x] 重入防护（reentrancy lock + nonce 先标记）。
- [x] 溢出防护（Solidity 0.8 内置；Rust 不用 unchecked）。
- [x] 访问控制（ADMIN/RELAYER/GUARDIAN）。
- [x] 输入验证（长度/链ID/timestamp）。
- [x] 空地址检查（recipient != 0）。
- [x] 事件记录关键状态。
- [x] 外部调用 Gas 上限 100k。
- [x] 仅白名单 facet delegatecall（Diamond selector 映射）。
- [x] nonce 防重放。

## D. 测试与验证
- [x] 攻击脚本优先 TDD：7 条攻击测试。
- [x] 正常流程测试：4 条。
- [x] 升级后存储持久性测试。
- [ ] EVM 覆盖率报告 >95%（待接入 hardhat-coverage）。
- [ ] Solana Anchor/Mollusk 实测（当前环境缺 cargo/anchor）。

## E. 运维与可观测
- [x] Pause/Resume/Safe Mode 控制。
- [x] Challenge bond 动态计算 + 上限。
- [ ] The Graph schemaVersion 策略落地。
- [ ] 7 年归档策略自动化脚本。
