# v6 真实商业闭环测试报告（角色驱动）

- 生成时间: 2026-03-03T13:01:40.133Z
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
| Support | PASSED | {"appealId":"72843b21-d9ed-4cc3-80be-545883aeac3e","payoutNc":2} |
| Finance | PASSED | {"usageNc":1010,"settledNc":1010,"riskPoolNc":45,"beforeRiskPoolNc":47} |
| Ecosystem | PASSED | {"protocol":"A2A","phase":"phase-1-reserved"} |
| Compliance | PASSED | {"sessionsVerified":3,"requireChainAnchor":true} |
| Reviewer | PASSED | {"allRolesCovered":true} |

## 商业用户流程结果
| Persona | Client | Session | Host | Anchor | Tx |
|---|---|---|---|---|---|
| free-user | biz-free-20260303T130140 | 47584723-886e-4d18-8322-a9c8e0ce7f7e | host-us-east-1 | confirmed | 0x305140b8a3ef89b5a3d85e302aeee7ed3839ce4642e9f3a7cf39ab993b240744 |
| residential-user | biz-resi-20260303T130140 | bec4b377-86e9-4a22-9296-23322d5e8807 | host-us-east-1 | confirmed | 0x668c6f8e8d097718248cf71d55521652f35051f37d5a336346dc2234c5e8c364 |
| sha-user | biz-sha-20260303T130140 | 9c86d527-fa6e-454c-a896-f54b6faa00a9 | host-us-east-1 | confirmed | 0xec40db6b75498e6504028d5f1332c28e78ddb34f42f5333d497ae1906471a352 |

## 财务对账
- beforeRiskPoolNc: 47
- usageNc: 1010
- settledNc: 1010
- riskPoolNc: 45

## 支持/申诉
- appealId: 72843b21-d9ed-4cc3-80be-545883aeac3e
- approvedPayoutNc: 2

## 运维快照
- alertsCount: 0
- topHosts: [{"id":"host-us-east-1","region":"us-east","level":"L2","status":"active","endpoint":"https://host-us-east-1.local/invoke","p95LatencyMs":153,"loadPct":56},{"id":"host-eu-1","region":"eu-central","level":"L0","status":"active","endpoint":"https://host-eu-1.local/invoke","p95LatencyMs":0,"loadPct":49},{"id":"host-us-west-1","region":"us-west","level":"L1","status":"active","endpoint":"https://host-us-west-1.local/invoke","p95LatencyMs":0,"loadPct":44}]

## 失败信息
- error: -
