# Coin-VPN 项目任务记录

> 项目: NeutralNet / Coin-VPN  
> 记录位置: `/Users/cnyirui/git/projects/coin-vpn/docs/TASK_RECORD.md`  
> 最后更新: 2026-03-01 23:49 CST

---

## 活跃任务

### git-kkl ⏳ 进行中
| 属性 | 值 |
|------|-----|
| **任务ID** | git-kkl |
| **标题** | R23 7天 soak 证据累积与结项 |
| **状态** | in_progress |
| **优先级** | P1 |
| **说明** | 时间窗口型任务，需满足 7 天证据周期后结项 |

---

## 历史任务（近期）

### git-8sr ✅ 已完成
| 属性 | 值 |
|------|-----|
| **任务ID** | git-8sr |
| **标题** | 线上与本地数据同步 |
| **状态** | closed |
| **完成时间** | 2026-03-01 |
| **关键结果** | token/v6 前后端同步与线上回归完成 |

相关文档:
- [SYNC_REPORT_git-8sr.md](./SYNC_REPORT_git-8sr.md)
- [PROJECT_STRUCTURE_CLARIFICATION.md](./PROJECT_STRUCTURE_CLARIFICATION.md)

### git-1nr ✅ 已完成
| 属性 | 值 |
|------|-----|
| **任务ID** | git-1nr |
| **标题** | coin-vpn 全量MD读取+进度总结+配置服务器信息提取 |
| **状态** | closed |
| **完成时间** | 2026-03-01 |
| **关键结果** | 形成项目全量 MD 清单与总结文档 |

### git-5t8 ✅ 已完成
| 属性 | 值 |
|------|-----|
| **任务ID** | git-5t8 |
| **标题** | 服务器域名账号信息盘点并建立长期维护文档 |
| **状态** | closed |
| **完成时间** | 2026-03-01 |
| **关键结果** | 新增并核验维护台账（服务器/域名/账号/前后台入口/Cloudflare） |

相关文档:
- [SERVER_DOMAIN_ACCOUNT_REGISTRY.md](./SERVER_DOMAIN_ACCOUNT_REGISTRY.md)

---

## 当前部署映射（已核验）

| 域名 | 本地源 | 服务器路径 | 当前状态 |
|------|--------|-----------|----------|
| token.residential-agent.com | web/ | /var/www/token-marzban | ✅ 200 + `/api/healthz` 正常 |
| v5.residential-agent.com | gpt-3d/ | /var/www/v5-residential-agent | ✅ 200 |
| v6.residential-agent.com | kimi-3d-v3-多国语言版本/app/dist | /var/www/v6-residential-agent | ✅ 200 + `/api/healthz` 正常 |

服务器信息:
- IP: `154.37.208.72`
- SSH 密钥: `/Users/cnyirui/git/key/id_ed25519_154_37_208_72`
- 后端服务: `token-neutralnet-core.service` (`127.0.0.1:18110`)
- 最近在线核验: `2026-03-01`

---

## 更新记录

| 时间 | 更新内容 |
|------|----------|
| 2026-03-01 | 创建任务记录文档并记录 `git-1nr` / `git-8sr` |
| 2026-03-01 23:26 | 按 beads 真实状态清理过时任务信息（活跃任务仅保留 `git-kkl`） |
| 2026-03-01 23:32 | 完成 `git-y46` 文档全量核查与状态纠偏 |
| 2026-03-01 23:49 | 完成 `git-5t8`：新增并验证服务器/域名/账号长期维护台账 |
