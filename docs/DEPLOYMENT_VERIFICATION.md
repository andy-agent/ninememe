# Coin-VPN 部署结构验证报告

> 验证时间: 2026-03-01  
> 服务器: 154.37.208.72  
> 验证人: Kimi

---

## 验证结论

✅ **V6 域名 (v6.residential-agent.com) 已确认嵌套后端 API**

V6 前端通过 Nginx 配置将 `/api/` 路径反向代理到后端服务，实现了前端嵌套后端 API 的结构。

---

## 详细部署结构

### Token 域名 (token.residential-agent.com)

```
前端: /var/www/token-marzban
      └── 纯静态 HTML 文件 (a2a_market.html, about.html, admin_*.html 等)
      
后端代理: Nginx location /api/ → http://127.0.0.1:18110/

结构: 前后端分离部署
```

### V5 域名 (v5.residential-agent.com)

```
前端: /var/www/v5-residential-agent
      └── 纯静态 HTML/JS 文件 (app.js, about.html, agents.html 等)
      
后端代理: 无 API 代理配置

结构: 纯前端部署
```

### V6 域名 (v6.residential-agent.com) ⭐ 嵌套后端

```
前端: /var/www/v6-residential-agent
      └── Vue/React SPA (index.html + assets/)
      
后端代理: Nginx location /api/ → http://127.0.0.1:18110/

结构: 前端嵌套后端API ✅
```

**Nginx 配置片段**:
```nginx
location /api/ {
    proxy_pass http://127.0.0.1:18110/;
    proxy_http_version 1.1;
    proxy_set_header Host $host;
    proxy_set_header X-Real-IP $remote_addr;
    proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    proxy_set_header X-Forwarded-Proto $scheme;
    proxy_read_timeout 60s;
}
```

---

## 后端服务

### 服务信息
- **服务名**: token-neutralnet-core.service
- **代码位置**: /root/code/coin-vpn/codex开发/neutralnet-core
- **监听地址**: 127.0.0.1:18110
- **状态**: ✅ active (running)

### API 端点验证
```bash
# 健康检查
curl https://token.residential-agent.com/api/healthz
# 结果: {"status":"ok","service":"neutralnet-core","backend":"file"}

# 项目信息
curl https://token.residential-agent.com/api/v1/project/intro
# 结果: 返回项目架构和 FR 覆盖状态

# V6 API (通过前端域名访问)
curl https://v6.residential-agent.com/api/healthz
# 结果: 同上 ✅
```

---

## 嵌套关系确认

| 域名 | 前端路径 | 后端代理 | 嵌套状态 |
|------|----------|----------|----------|
| token.residential-agent.com | /var/www/token-marzban | /api/ → :18110 | ✅ 分离+代理 |
| v5.residential-agent.com | /var/www/v5-residential-agent | 无 | ❌ 纯前端 |
| **v6.residential-agent.com** | **/var/www/v6-residential-agent** | **/api/ → :18110** | **✅ 嵌套** |

**共用后端**: 所有配置了 `/api/` 代理的域名都指向同一个后端服务 (port 18110)

---

## 本地到服务器映射

| 本地路径 | 服务器路径 | 域名 |
|----------|-----------|------|
| /Users/cnyirui/git/projects/coin-vpn/web | /var/www/token-marzban | token.residential-agent.com |
| /Users/cnyirui/git/projects/coin-vpn/gpt-3d | /var/www/v5-residential-agent | v5.residential-agent.com |
| /Users/cnyirui/git/projects/coin-vpn/kimi-3d-v3-多国语言版本/app/dist | /var/www/v6-residential-agent | v6.residential-agent.com |
| /Users/cnyirui/git/projects/coin-vpn/codex开发/neutralnet-core | /root/code/coin-vpn/codex开发/neutralnet-core | :18110 (后端) |

---

## 状态确认

✅ V6 前端已成功嵌套后端 API
✅ 后端服务运行正常
✅ Nginx 反向代理配置正确
✅ 本地到服务器同步已完成 (git-8sr)

---

*验证完成 - 部署结构符合预期*
