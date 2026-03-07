# 任务执行计划: git-8sr (线上与本地数据同步) - 已更新

> 更新时间: 2026-03-01  
> 任务ID: git-8sr  
> 状态: 执行中  
> ⚠️ 重要更新: 基于项目结构澄清修正

---

## 修正说明

基于 `PROJECT_STRUCTURE_CLARIFICATION.md` 的发现，本计划已更新：

1. **前端源修正**: 实际前端在 `kimi-3d-v3-多国语言版本/app`，不在 `codex开发/neutralnet-portal`
2. **neutralnet-portal 状态**: 已弃用，不同步
3. **V6 域名**: 实际部署的是 `kimi-3d-v3` 版本

---

## 任务目标

以本地仓库为基准，同步后端与前端到 token/v6 开发服务器，并完成反向一致性校验与线上回归。

---

## 环境信息（已更新）

### 本地环境
| 组件 | 实际路径 | 说明 |
|------|----------|------|
| 后端 | `/Users/cnyirui/git/projects/coin-vpn/codex开发/neutralnet-core` | ⭐ 同步目标 |
| V6 前端 | `/Users/cnyirui/git/projects/coin-vpn/kimi-3d-v3-多国语言版本/app` | ⭐ 同步目标 |
| 旧前端 | `/Users/cnyirui/git/projects/coin-vpn/codex开发/neutralnet-portal` | ⚠️ 已弃用，不同步 |

### 服务器环境 (154.37.208.72)
| 组件 | 路径 | 服务 | 域名 |
|------|------|------|------|
| Token 前端 | `/var/www/token-marzban` | Nginx | token.residential-agent.com |
| 后端 | `/root/code/coin-vpn/codex开发/neutralnet-core` | token-neutralnet-core.service:18110 | token.residential-agent.com/api |
| V6 前端 | `/var/www/v6-residential-agent` | Nginx | v6.residential-agent.com |

---

## 执行步骤（已更新）

### Phase 1: 预检查 ✅
- [x] 确认本地目录结构
- [x] 确认服务器连接正常
- [x] 确认服务运行状态
- [x] 创建服务器端备份
- [ ] 检查 kimi-3d-v3 本地更改

### Phase 2: 后端同步 (neutralnet-core)
- [ ] 备份服务器端后端代码
- [ ] rsync 同步本地代码到服务器
- [ ] 在服务器端执行 `npm ci && npm run build`
- [ ] 重启 token-neutralnet-core.service
- [ ] 验证服务启动成功
- [ ] 执行 API 健康检查

### Phase 3: V6 前端同步 (kimi-3d-v3)
- [ ] 本地构建 kimi-3d-v3/app
- [ ] 备份服务器端 V6 前端
- [ ] rsync 同步 dist/ 到服务器
- [ ] 验证静态文件部署
- [ ] 执行前端页面访问测试

### Phase 4: 一致性校验
- [ ] 后端文件列表对比
- [ ] 前端构建产物对比
- [ ] 关键文件 MD5 校验

### Phase 5: 线上回归
- [ ] Token API 回归测试
- [ ] V6 前端功能测试
- [ ] 核心业务流验证

---

## 排除项（重要）

不同步以下内容：
- `codex开发/neutralnet-portal` - 已弃用的旧前端
- 各目录的 `node_modules/` - 服务器端重新安装
- 各目录的 `.git/` - 不需要同步版本控制

---

## 风险评估

| 风险 | 等级 | 缓解措施 |
|------|------|----------|
| 服务中断 | 中 | 快速重启，准备回滚 |
| 前端兼容 | 中 | 保留备份，可快速切回 |
| 构建失败 | 低 | 先在本地验证构建 |

---

## 回滚方案

```bash
# 后端回滚
systemctl stop token-neutralnet-core.service
rm -rf /root/code/coin-vpn/codex开发/neutralnet-core
mv /root/code/coin-vpn/codex开发/neutralnet-core.backup-<timestamp> \
   /root/code/coin-vpn/codex开发/neutralnet-core
systemctl start token-neutralnet-core.service

# V6 前端回滚
rm -rf /var/www/v6-residential-agent
mv /var/www/v6-residential-agent.backup-<timestamp> /var/www/v6-residential-agent
nginx -s reload
```

---

## 执行记录

| 时间 | 步骤 | 结果 | 备注 |
|------|------|------|------|
| 2026-03-01 | 预检查 | 通过 | 服务运行正常 |
| 2026-03-01 | 备份创建 | 完成 | 前后端已备份 |
| 2026-03-01 | 结构澄清 | 完成 | 更新了前端源路径 |

---

## 下一步行动

继续执行 Phase 2: 后端同步 (neutralnet-core)
