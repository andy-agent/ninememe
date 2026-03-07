# v6 四轮回归报告

- 生成时间: 2026-03-03T12:52:26.987Z
- 前端站点: https://v6.residential-agent.com
- API 站点: https://v6.residential-agent.com
- 回归模式: same-origin
- 真链强校验: ON
- RPC 回执校验: ON
- 节点来源: /Users/cnyirui/git/projects/vpn

## 汇总
- 网站逻辑检查: PASS
- 用户回归轮次: 4/4 通过

## 轮次结果

| Round | Name | Status | Host | Client |
|---|---|---|---|---|
| 1 | free-user-baseline | PASSED | host-us-east-1 | reg-user-free-20260303T125136 |
| 2 | residential-user | PASSED | host-us-east-1 | reg-user-resi-20260303T125136 |
| 3 | sha-user-fallback-region | PASSED | host-us-east-1 | reg-user-sha-20260303T125136 |
| 4 | compat-alias-user | PASSED | host-us-east-1 | reg-user-alias-20260303T125136 |

## 节点模拟来源
- sim-host-1: INS-US-REALITY (154.36.173.97:443, US, p95=112ms)
- sim-host-2: US-DIRECT-REALITY (75.40.140.25:443, US, p95=112ms)
- sim-host-3: direct2602280001 (75.40.140.25:443, US, p95=112ms)