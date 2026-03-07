# 需求文档索引 - coin-vpn

- 更新时间: 2026-02-28 11:31 CST
- 需求真源: `/Users/cnyirui/git/projects/coin-vpn/终局草案/NeutralNet_开发说明书_Agent交付版_V23.md`

## 当前对齐的关键需求
- FR-002 显式分级路由:
  - 请求输入必须支持 `needs_residential`、`needs_sha`。
  - 路由候选应体现家庭IP节点能力（residential）与 SHA 能力。
- FR-007 NC 离链账本:
  - 结算主路径为离链记账（WAL + snapshot + replay + 日结净额）。
  - 链上发布为锚定/发布阶段，不要求逐笔链上写入。

## 前后端映射（2026-02-28 已落地）
- 后端:
  - `POST /v1/sessions/discover` 支持 `needsResidential`、`needsSha`。
  - `GET /v1/blockchain/status` 输出链上部署阶段、测试入口和闭环证据接口。
  - `GET /v1/project/intro` 输出项目介绍与 FR 覆盖映射。
  - `GET /v1/blockchain/records` 输出账本记录查询结果。
  - `GET /v1/blockchain/receipts` 输出审计回执查询结果。
  - `GET /v1/portal/admin` 输出后台聚合查询页面。
  - `POST /v1/demo/run` 一次调用执行 discover->handshake->invoke->close->settle。
- 前端:
  - `https://token.residential-agent.com` 为 NeutralNet 门户（前后端嵌套导航）。
  - `GET /v1/demo/page` 提供轻量闭环验证台（兼容入口保留）。

## 说明
- `doc/需求文档/` 为项目内快速索引目录，业务需求以 V23 文档为准。

## 实现验收基线（新增）
- 实现对齐与开发验收标准：`/Users/cnyirui/git/projects/coin-vpn/终局草案/NeutralNet_开发说明书_实现对齐_V24.1.md`
- 说明：V24.1 已一次性修复 V24 的 6 项过期差距，并作为当前“开发完成判定”的标准。
