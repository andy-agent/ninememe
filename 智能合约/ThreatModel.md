# Threat Model (STRIDE)

## S — Spoofing
- 威胁：伪造中继签名提交消息。
- 缓解：签名位图阈值检查（>=3/5）、治理维护 relayer 集合、domain separator 绑定链与合约。

## T — Tampering
- 威胁：消息 payload 被篡改。
- 缓解：`payload_hash == keccak256(payload)` 强校验；固定 253 字节布局拒绝畸形输入。

## R — Repudiation
- 威胁：事后否认消息提交或升级行为。
- 缓解：关键状态变更 emit 事件；升级通过 DiamondCut 记录；保留 nonce->processed 历史。

## I — Information Disclosure
- 威胁：调试日志泄露敏感密钥。
- 缓解：链上仅存必要字段；运维流程禁止写入私钥/助记词到日志。

## D — Denial of Service
- 威胁：高 Gas 或恶意回调耗尽资源。
- 缓解：回调 Gas 上限 100k、暂停机制、Safe Mode、消息队列节流与重放。

## E — Elevation of Privilege
- 威胁：非管理员执行升级或紧急操作。
- 缓解：ADMIN/GUARDIAN 角色分离；`diamondCut` 仅 ADMIN；pause 仅 GUARDIAN。

## 附加高风险场景
1. 跨链重放：nonce 唯一映射 + 域分隔。
2. 升级错槽：统一 AppStorage、禁止删除存储槽、升级前后做 layout diff。
3. Solana 分叉恢复：最小 finality slot 与乐观窗口约束。
