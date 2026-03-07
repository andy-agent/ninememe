# 任务执行计划: git-8sr (线上与本地数据同步)

> 创建时间: 2026-03-01  
> 任务ID: git-8sr  
> 状态: 执行中

---

## 任务目标

以本地仓库为基准，同步 web 与 neutralnet-core 到 token 开发服务器，并完成反向一致性校验与线上回归。

---

## 环境信息

### 本地环境
| 组件 | 路径 |
|------|------|
| neutralnet-core | `/Users/cnyirui/git/projects/coin-vpn/codex开发/neutralnet-core` |
| neutralnet-portal (web) | `/Users/cnyirui/git/projects/coin-vpn/codex开发/neutralnet-portal` |

### 服务器环境 (154.37.208.72)
| 组件 | 路径 | 服务 |
|------|------|------|
| 前端部署 | `/var/www/token-marzban` | Nginx |
| 后端部署 | `/root/code/coin-vpn/codex开发/neutralnet-core` | token-neutralnet-core.service |
| 服务端口 | 18110 | systemd |

---

## 执行步骤

### Phase 1: 预检查
- [x] 确认本地目录存在
- [x] 确认服务器连接正常
- [x] 确认服务运行状态
- [ ] 创建服务器端备份
- [ ] 检查本地代码是否有未提交更改

### Phase 2: 后端同步 (neutralnet-core)
- [ ] 备份服务器端后端代码
- [ ] rsync 同步本地代码到服务器
- [ ] 在服务器端执行 `npm ci && npm run build`
- [ ] 重启 token-neutralnet-core.service
- [ ] 验证服务启动成功
- [ ] 执行 API 健康检查

### Phase 3: 前端同步 (web/portal)
- [ ] 备份服务器端前端代码
- [ ] rsync 同步本地 portal 到服务器
- [ ] 验证静态文件部署
- [ ] 执行前端页面访问测试

### Phase 4: 一致性校验
- [ ] 文件列表对比
- [ ] 关键文件 MD5 校验
- [ ] 反向确认: 服务器→本地文件一致性

### Phase 5: 线上回归
- [ ] API 端点回归测试
- [ ] 前端页面功能测试
- [ ] 核心业务流验证

---

## 风险评估

| 风险 | 等级 | 缓解措施 |
|------|------|----------|
| 服务中断 | 中 | 使用快速重启，准备回滚方案 |
| 数据丢失 | 低 | 同步前创建完整备份 |
| 配置错误 | 中 | 保留配置文件，仅同步代码 |
| 依赖问题 | 低 | 在服务器端重新安装依赖 |

---

## 回滚方案

```bash
# 后端回滚
systemctl stop token-neutralnet-core.service
rm -rf /root/code/coin-vpn/codex开发/neutralnet-core
mv /root/code/coin-vpn/codex开发/neutralnet-core.backup-<timestamp> /root/code/coin-vpn/codex开发/neutralnet-core
systemctl start token-neutralnet-core.service

# 前端回滚
rm -rf /var/www/token-marzban
mv /var/www/token-marzban.backup-<timestamp> /var/www/token-marzban
nginx -s reload
```

---

## 执行记录

| 时间 | 步骤 | 结果 | 备注 |
|------|------|------|------|
| 2026-03-01 | 预检查 | 通过 | 服务运行正常 |

---

## 下一步行动

继续执行 Phase 2: 后端同步
