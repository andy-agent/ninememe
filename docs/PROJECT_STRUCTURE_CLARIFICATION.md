# 项目结构澄清与更新记录

> 更新时间: 2026-03-01  
> 记录人: Kimi  
> 关联任务: git-8sr (线上与本地数据同步)

---

## 重要发现

### 1. 前端源实际位置
**历史记录有误**，实际前端代码不在 `codex开发/neutralnet-portal`，而是在：

```
/Users/cnyirui/git/projects/coin-vpn/kimi-3d-v3-多国语言版本/app
```

部署时使用的前端源：
- **V6 域名**: `v6.residential-agent.com`
- **源目录**: `/Users/cnyirui/git/projects/coin-vpn/kimi-3d-v3-多国语言版本/app`
- **构建输出**: `dist/` 目录
- **部署目标**: `/var/www/v6-residential-agent`

### 2. codex开发 目录实际结构

```
codex开发/
├── .git/                          # Git 仓库
├── neutralnet-core/               # ⭐ 后端 API 服务 (Node.js/TypeScript)
│   ├── src/                       # 源代码
│   ├── dist/                      # 编译输出
│   ├── tests/                     # 测试文件
│   ├── migrations/                # 数据库迁移
│   ├── artifacts/                 # 构建产物
│   │   ├── load-test/            # 压力测试报告
│   │   ├── regression/           # 回归测试报告
│   │   └── joint-debug/          # 联调记录
│   └── package.json              # 后端依赖
│
└── neutralnet-portal/             # ⚠️ 旧版前端（仅3文件，已弃用）
    ├── index.html                # 简单门户页
    ├── app.js                    # 简单脚本
    └── styles.css                # 简单样式
```

### 3. 前端项目实际结构

**kimi-3d-v3-多国语言版本/**（实际使用的前端）
```
kimi-3d-v3-多国语言版本/
├── app/                          # ⭐ Vue/React 前端应用
│   ├── src/                      # 源代码
│   ├── public/                   # 静态资源
│   ├── dist/                     # 构建输出（部署用）
│   └── package.json             # 前端依赖
│
├── NeutralNet_V9/               # V9 版本资源
├── NeutralNet_V9_Final/         # V9 最终版
├── strategy_docs/               # 策略文档
└── NeutralNet_V9_三套对外资料体系.md  # 对外资料
```

---

## 部署映射关系（已更新）

| 域名 | 本地源路径 | 服务器部署路径 | 类型 |
|------|-----------|---------------|------|
| token.residential-agent.com | `/Users/cnyirui/git/projects/coin-vpn/web` (历史) | `/var/www/token-marzban` | 前端 |
| token.residential-agent.com/api | `/Users/cnyirui/git/projects/coin-vpn/codex开发/neutralnet-core` | `/root/code/.../neutralnet-core` | 后端 |
| v5.residential-agent.com | `/Users/cnyirui/git/projects/coin-vpn/gpt-3d` | `/var/www/v5-residential-agent` | 前端 |
| v6.residential-agent.com | `/Users/cnyirui/git/projects/coin-vpn/kimi-3d-v3-多国语言版本/app` | `/var/www/v6-residential-agent` | 前端 |

---

## 历史记录修正

### 2026-02-28 部署记录修正

**原记录**:
```
Frontend source: /Users/cnyirui/git/projects/coin-vpn/web
```

**实际**:
```
Token 前端: /Users/cnyirui/git/projects/coin-vpn/web (历史版本)
V6 前端: /Users/cnyirui/git/projects/coin-vpn/kimi-3d-v3-多国语言版本/app
V5 前端: /Users/cnyirui/git/projects/coin-vpn/gpt-3d
```

---

## 前后端嵌套说明

codex开发 目录虽然包含前后端，但：
1. **neutralnet-core** 是纯后端代码，无前端文件嵌套
2. **neutralnet-portal** 是独立简单门户，未与后端代码混合
3. 实际复杂前端在 `kimi-3d-v3-多国语言版本/app`，完全独立于后端

---

## 同步任务更新 (git-8sr)

基于以上澄清，同步任务应包含：

### 需要同步的组件
1. **后端**: `codex开发/neutralnet-core` → 服务器
2. **V6 前端**: `kimi-3d-v3-多国语言版本/app` → 服务器（如需要）

### 排除项
- `neutralnet-portal` - 已弃用，不同步
- `node_modules/` - 服务器端重新安装
- `dist/` - 服务器端重新构建

---

## 后续行动

1. 更新部署记录文档中的源路径映射
2. 清理 neutralnet-portal 或标记为归档
3. 标准化前端目录命名（建议统一放在 web/ 或 frontend/ 下）

---

*此文档修正了历史记录中的路径错误，确保后续同步任务基于正确的目录结构*
