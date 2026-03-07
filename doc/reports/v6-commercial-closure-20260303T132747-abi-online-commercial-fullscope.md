# v6 真实商业闭环测试报告（角色驱动）

- 生成时间: 2026-03-03T13:27:47.865Z
- 前端站点: https://v6.residential-agent.com
- API 站点: https://v6.residential-agent.com
- 真链强校验: ON
- RPC 回执校验: ON

## 需求映射上下文
- canonical: /Users/cnyirui/git/projects/coin-vpn/docs/requirements.md
- mapping: /Users/cnyirui/git/projects/coin-vpn/doc/需求文档/README.md
- strategy: /Users/cnyirui/git/projects/coin-vpn/研究草案/kimi-v19.md
- FR-002 present: YES
- FR-007 present: YES

## 前端覆盖
| Route | Status | Marker | Result |
|---|---|---|---|
| / | 200 | YES | PASS |
| /dashboard | 200 | YES | PASS |
| /dashboard/projects | 200 | YES | PASS |
| /dashboard/endpoints | 200 | YES | PASS |
| /dashboard/sessions | 200 | YES | PASS |
| /dashboard/policy-studio | 200 | YES | PASS |
| /dashboard/evidence-vault | 200 | YES | PASS |
| /dashboard/incidents | 200 | YES | PASS |
| /dashboard/risk-pool | 200 | YES | PASS |
| /dashboard/settlements | 200 | YES | PASS |
| /dashboard/billing | 200 | YES | PASS |
| /dashboard/agents | 200 | YES | PASS |
| /dashboard/hosts | 200 | YES | PASS |
| /dashboard/rbac | 200 | YES | PASS |
| /dashboard/audit-logs | 200 | YES | PASS |
| /login | 200 | YES | PASS |
| /register | 200 | YES | PASS |

## 后端能力覆盖
- /api/healthz
- /api/v1/project/intro
- /api/v1/blockchain/status
- /api/v1/sessions/discover
- /api/v1/sessions/handshake
- /api/v1/sessions/:id/invoke
- /api/v1/sessions/:id/close
- /api/v1/settlements/netting
- /api/v1/blockchain/records
- /api/v1/blockchain/receipts
- /api/v1/blockchain/anchors
- /api/v1/audit/receipts/:sessionId
- /api/v1/ops/dashboard
- /api/v1/ops/alerts
- /api/v1/ops/hosts
- /api/v1/admin/policies
- /api/v1/appeals
- /api/v1/hosts/:id/sla
- /api/v1/a2a/handshake
- /api/v1/demo/page
- /api/v1/portal/admin

## 角色覆盖
| Role | Status | Evidence |
|---|---|---|
| Architect | PASSED | {"healthz":200,"project":"NeutralNet","chainEnabled":true,"chainId":11155111,"frontendRoutesCovered":17,"fr002DiscoverAlias":true,"fr007EvidenceApis":7} |
| Security | PASSED | {"invalidPolicyStatus":400} |
| Operator | PASSED | {"policyPatched":true,"policyRestored":true} |
| Developer | PASSED | {"personaCount":3,"confirmedAnchors":3} |
| Support | PASSED | {"appealId":"458ac0df-8fce-4857-953a-6df1c1fb5a9a","payoutNc":2} |
| Finance | PASSED | {"usageNc":1160,"settledNc":1160,"riskPoolNc":51,"beforeRiskPoolNc":53} |
| Ecosystem | PASSED | {"protocol":"A2A","phase":"phase-1-reserved"} |
| Compliance | PASSED | {"sessionsVerified":3,"requireChainAnchor":true} |
| Reviewer | PASSED | {"allRolesCovered":true} |

## 商业用户流程结果
| Persona | Client | Session | Host | Anchor | Tx |
|---|---|---|---|---|---|
| free-user | biz-free-20260303T132747 | 72c89b89-c3a2-465f-8872-b036ade38d1c | host-us-east-1 | confirmed | 0x6ba303e659fd9608ad9072263db8b07b97be9fc1855e5150e1e512c5cf901c4a |
| residential-user | biz-resi-20260303T132747 | 51172f2f-49d9-4de0-a22b-49eafdd60fbb | host-us-east-1 | confirmed | 0xe55f496b035391ddbe1e7535059c838cd89d4ea15be43a7fc4a813448e8cff9d |
| sha-user | biz-sha-20260303T132747 | c71aca41-7d4c-40bb-a4ac-2ba5f5b49d63 | host-us-east-1 | confirmed | 0x42f568c6e5555a4411ffae708eebd0e5269a45be2eaec9dd9d196e75e84627ee |

## 财务对账
- beforeRiskPoolNc: 53
- usageNc: 1160
- settledNc: 1160
- riskPoolNc: 51

## 支持/申诉
- appealId: 458ac0df-8fce-4857-953a-6df1c1fb5a9a
- approvedPayoutNc: 2

## 运维快照
- alertsCount: 0
- topHosts: [{"id":"host-us-east-1","region":"us-east","level":"L2","status":"active","endpoint":"https://host-us-east-1.local/invoke","p95LatencyMs":153,"loadPct":56},{"id":"host-eu-1","region":"eu-central","level":"L0","status":"active","endpoint":"https://host-eu-1.local/invoke","p95LatencyMs":0,"loadPct":49},{"id":"host-us-west-1","region":"us-west","level":"L1","status":"active","endpoint":"https://host-us-west-1.local/invoke","p95LatencyMs":0,"loadPct":44}]

## 失败信息
- error: -
