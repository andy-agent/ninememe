# coin-vpn (NeutralNet) 项目总结文档

**更新时间**: 2026-03-01 23:49 CST  
**文档位置**: `/Users/cnyirui/git/projects/coin-vpn/doc/PROJECT_SUMMARY.md`  
**项目路径**: `/Users/cnyirui/git/projects/coin-vpn`

---

## 1. 项目名称和概述

### 1.1 项目基本信息
- **项目名称**: coin-vpn (NeutralNet)
- **项目类型**: 跨主权 AI 基础设施协议
- **维护者**: cnyirui
- **项目性质**: non-git 项目（文档与代码混合管理）

### 1.2 项目概述
NeutralNet 是一个跨主权 AI 基础设施协议项目，主要包含：
- **后端服务**: Node.js (TypeScript) 实现的 NeutralNet Core API
- **前端应用**: 多个版本迭代（v5/v6/token）的多语言静态站点
- **核心功能**: 
  - AI 代理发现与路由（A2A 协议兼容）
  - 区块链账本与审计系统
  - 策略管理与合规审计
  - 多语言国际化支持（10种语言）

### 1.3 部署域名
| 域名 | 用途 | 状态 |
|------|------|------|
| `token.residential-agent.com` | Token 门户站（前后端嵌套） | ✅ 在线 |
| `v5.residential-agent.com` | V5 静态站（GPT-3D版本） | ✅ 在线 |
| `v6.residential-agent.com` | V6 控制台（Kimi-3D-v2多语言版） | ✅ 在线 |

---

## 2. 主要任务列表

### 2.1 已完成的任务（beads 任务统计）

| 任务ID | 任务标题 | 类型 | 状态 |
|--------|----------|------|------|
| git-0c8 | 部署 token.residential-agent.com 前后端到154开发服务器 | task | ✅ 已关闭 |
| git-0in | 完成 FR-014/FR-015 并执行回归 | feature | ✅ 已关闭 |
| git-85n | 补齐token域名证书与区块链/家庭IP闭环页面 | task | ✅ 已关闭 |
| git-qxz | 重构token域名前后端门户与记录查询逻辑 | task | ✅ 已关闭 |
| git-llm | 产出V24.1修订稿并按其完成验收收口 | task | ✅ 已关闭 |
| git-l2s | 补齐 FR-013/FR-014/EX-006 接口自动化回归覆盖 | task | ✅ 已关闭 |
| git-4oi | web静态页面功能嵌套改造 | feature | ✅ 已关闭 |
| git-mgw | 部署web目录到token前端并在线回归 | task | ✅ 已关闭 |
| git-bac | web多语言切换（10语言） | feature | ✅ 已关闭 |
| git-jx0 | web全量页面重校验并重新接入后端 | task | ✅ 已关闭 |
| git-huw | 多语言全量正文翻译修复 | bug | ✅ 已关闭 |
| git-76l | 部署 v5 静态站到 v5.residential-agent.com | task | ✅ 已关闭 |
| git-w7n | 部署 kimi-3d 到 v6.residential-agent.com | task | ✅ 已关闭 |
| git-dc1 | 对比 kimi-3d 与 kimi-3d-v2 并按结果更新 v6 | task | ✅ 已关闭 |
| git-teu | 发布 gpt-3d-v1 到 v5 域名 | task | ✅ 已关闭 |
| git-pah | 重新覆盖发布 kimi-3d-v2 到 v6 | task | ✅ 已关闭 |
| git-pnu | v6设计对齐与前后端嵌套自动化 | task | ✅ 已关闭 |
| git-dvf | v6四轮网站与用户回归（节点模拟host） | task | ✅ 已关闭 |
| git-w1w | 发布 gpt-3d 到 v5 并统一 dashboard 链接 | task | ✅ 已关闭 |
| git-ft8 | v6多语言v3更新与本地+线上四轮回归 | task | ✅ 已关闭 |
| git-0v4 | v6按v3新原型再次更新并发布 | task | ✅ 已关闭 |
| git-92l | 修复 v5 security/components 页面无渲染 | bug | ✅ 已关闭 |
| git-tl4 | 修复 v5/v6 同时可访问 | bug | ✅ 已关闭 |
| git-e39 | 修复token域名证书回退导致CA无效 | bug | ✅ 已关闭 |
| git-yvz | 多项目全量扫描与独立记录基线 | task | ✅ 已关闭 |
| git-1nr | coin-vpn 全量MD读取+进度总结+配置服务器信息提取 | task | ✅ 已关闭 |
| git-8sr | 线上与本地数据同步 | task | ✅ 已关闭 |
| git-5t8 | 服务器域名账号信息盘点并建立长期维护文档 | task | ✅ 已关闭 |

### 2.2 未完成的任务

| 任务ID | 任务标题 | 类型 | 状态 | 备注 |
|--------|----------|------|------|------|
| git-kkl | R23 7天soak证据累积与结项 | task | ⏳ 进行中 | 时间窗口型任务，需满7天后结项 |

---

## 3. 当前进度百分比

### 3.1 整体进度概览

```
总体完成度: ████████████████████░░ 97%
```

### 3.2 各模块进度

| 模块 | 进度 | 说明 |
|------|------|------|
| NeutralNet Core 后端开发 | 100% | FR-001 ~ FR-015 全部实现并通过回归 |
| Token 门户前后端 | 100% | 项目介绍/区块链查询/闭环演练/运维策略/后台嵌套 |
| V5 静态站 (GPT-3D) | 100% | Console 链接统一为 `/dashboard/.../`，Three.js 本地化 |
| V6 控制台 (Kimi-3D-v2) | 100% | 多语言版本（10语言），前后端嵌套，API驱动 |
| Web 静态页功能嵌套 | 100% | 136页面全量接入后端能力，10语言切换 |
| 自动化回归覆盖 | 100% | 17个测试文件全部通过 |
| 7天 Soak 证据累积 | ~60% | git-kkl 进行中，需等待时间窗口 |

### 3.3 功能实现统计
- **功能需求 (FR)**: 15/15 (100%)
- **扩展接口 (EX)**: 6/6 (100%)
- **测试覆盖率**: 10 files / 17 tests (全部通过)
- **已部署域名**: 3/3 (token, v5, v6)

---

## 4. 关键里程碑

### 4.1 主要里程碑时间线

| 日期 | 里程碑 | 说明 |
|------|--------|------|
| 2026-02-18 | V26 自动开发任务完成 | Node-10~14 全部通过，结算幂等/策略校验/Failover/约束迁移 |
| 2026-02-27 | 项目迁移到 canonical 路径 | `/Users/cnyirui/git/projects/coin-vpn`，移除 legacy 软连接 |
| 2026-02-27 | FR-014/FR-015 完成 | A2A 兼容层与策略审计功能实现并通过回归 |
| 2026-02-28 | Token 域名部署上线 | `token.residential-agent.com` 前后端部署，证书修复 |
| 2026-02-28 | V24.1 修订稿发布 | 作为实现验收基线，17项测试全部通过 |
| 2026-02-28 | Web 多语言功能上线 | 10语言切换，136页面全量接入，正文翻译修复 |
| 2026-02-28 | V5 域名部署 | `v5.residential-agent.com` GPT-3D 版本上线 |
| 2026-02-28 | V6 域名部署 | `v6.residential-agent.com` Kimi-3D-v2 多语言版本上线 |
| 2026-03-01 | V6 多语言原型更新 | 合并 v3 多语言版本，本地+线上四轮回归通过 |

### 4.2 核心交付物

1. **NeutralNet Core API** (`codex开发/neutralnet-core/`)
   - RESTful API: `/api/v1/*`
   - 服务端口: `127.0.0.1:18110`
   - 部署方式: systemd (`token-neutralnet-core.service`)

2. **Token 门户前端** (`web/`)
   - 136 个 HTML 页面
   - 10 语言国际化支持
   - 后端功能嵌套模块

3. **V5 静态站** (`gpt-3d/`)
   - Console 目录式路由 (`/dashboard/.../`)
   - Three.js 本地化依赖

4. **V6 控制台** (`kimi-3d-v2/app/`)
   - React + Vite 构建
   - 14 个控制台页面
   - API 驱动的实时数据展示

---

## 5. 待解决问题

### 5.1 当前待解决问题

| 问题 | 优先级 | 状态 | 预计解决时间 |
|------|--------|------|--------------|
| R23 7天 soak 证据累积与结项 | P1 | ⏳ 进行中 | 2026-03-06 (满7天) |

### 5.2 已知限制与注意事项

1. **证书管理**: token/v5/v6 域名使用 Let's Encrypt 证书，有效期至 2026-05-29，需定期续期
2. **Nginx 配置**: 多个域名共享 `dev-projects.conf`，修改时需注意不互相影响
3. **V6 后端依赖**: V6 `/api` 反代到 `token-neutralnet-core.service`，后端重启会影响 V6 API

### 5.3 技术债务

1. **历史 lint 问题**: `kimi-3d-v2/app` 存在遗留历史 lint 问题未清理（不影响功能）
2. **Python 环境**: `kimi开发/neutralnet` 使用 `.venv312`，shebang 路径需保持 canonical
3. **备份目录**: 服务器上存在多个备份目录，需定期清理以释放空间

---

## 6. 下一步行动

### 6.1 近期行动（1-3天）

1. **关闭 git-kkl 任务** (2026-03-06 后)
   - 汇总 7 天 soak 证据
   - 生成最终运行期验证报告
   - 关闭 beads 任务

### 6.2 中期行动（1-2周）

1. **文档持续更新**
   - 定期更新 `doc/` 目录下的运行/变更/回归记录
   - 保持 beads 任务状态同步

2. **部署与证书周期核验**
   - 每周执行 `token/v5/v6` 在线可达与 API 健康检查
   - 在证书到期前（`2026-05-29`）完成续期与回归

### 6.3 长期维护建议

1. **证书自动化**: 配置 certbot 自动续期，避免手动干预
2. **监控告警**: 完善 154 服务器的健康检查与告警机制
3. **代码清理**: 定期清理服务器备份目录，释放磁盘空间
4. **测试增强**: 补充更多 E2E 场景测试，提高覆盖率

---

## 附录

### A. 关键文档索引

| 文档路径 | 说明 |
|----------|------|
| `doc/project-record.md` | 项目身份、路径映射、所有权 |
| `doc/run-record.md` | 运行时、部署、操作执行日志 |
| `doc/change-record.md` | 变更历史与意图 |
| `doc/regression-record.md` | 验证证据与回归结果 |
| `doc/task-record.md` | 任务执行跟踪 |
| `doc/task-review.md` | 任务回顾 |
| `docs/requirements.md` | 需求基线 |
| `docs/implementation-plan.md` | 实现计划 |
| `docs/development-log.md` | 开发日志 |
| `docs/regression-report.md` | 回归报告 |
| `docs/SERVER_DOMAIN_ACCOUNT_REGISTRY.md` | 服务器/域名/账号长期维护台账 |

### B. 服务器配置信息

| 配置项 | 值 |
|--------|-----|
| 开发服务器 IP | 154.37.208.72 |
| 后端服务端口 | 127.0.0.1:18110 |
| 后端服务名 | token-neutralnet-core.service |
| Web 根目录 | /var/www/token-marzban |
| V5 根目录 | /var/www/v5-residential-agent |
| V6 根目录 | /var/www/v6-residential-agent |
| Nginx 配置 | /etc/nginx/sites-available/dev-projects.conf |
| 最近在线核验 | 2026-03-01 23:49（token/v5/v6=200，API健康检查通过） |

### C. 常用命令参考

```bash
# 构建前端
cd kimi-3d-v2/app && npm ci && npm run build

# 执行回归测试
cd codex开发/neutralnet-core && npm run regression

# V6 部署脚本
bash scripts/deploy_v6_nested.sh

# 四轮回归测试（本地）
REGRESSION_BASE_URL=http://127.0.0.1:4173 \
REGRESSION_API_BASE_URL=https://v6.residential-agent.com \
REGRESSION_REPORT_TAG=local \
node scripts/run_v6_4round_regression.mjs

# 四轮回归测试（线上）
REGRESSION_BASE_URL=https://v6.residential-agent.com \
REGRESSION_API_BASE_URL=https://v6.residential-agent.com \
REGRESSION_REPORT_TAG=server \
node scripts/run_v6_4round_regression.mjs
```

---

**文档维护**: 本文档由自动化流程生成，后续更新请同步修改相关源文件。
