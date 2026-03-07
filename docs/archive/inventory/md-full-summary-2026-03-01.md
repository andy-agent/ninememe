# coin-vpn 全量MD总结记录（2026-03-01）

> 说明：本文件是 2026-03-01 当次扫描快照。  
> 当前实时任务状态与在线运行状态请以 `doc/PROJECT_SUMMARY.md` 和 `docs/TASK_RECORD.md` 为准。

## 任务信息
- 总任务（bd）：
  - git-42m
- 分支任务（bd）：
  - git-1nr
- 执行范围：
  - 读取 coin-vpn 下全部 *.md 文件（全量口径）
  - 生成项目进度总结
  - 提取配置、服务器与部署相关信息

## 全量读取结果
- 全量 MD 文件数：1238
- 业务 MD 文件数（排除依赖目录）：171
- 全量目录分布（Top）：kimi-3d-v2:701, codex开发:395, kimi开发:32, kimi-3d-v3-多国语言版本:30, gpt-3d:26, doc:20, 终局草案:13, kimi设计md:8
- 业务目录分布（Top）：kimi-3d-v3-多国语言版本:30, kimi-3d-v2:29, gpt-3d:26, kimi开发:21, doc:20, 终局草案:13, codex开发:11, kimi设计md:8
- 全量清单：
  - /Users/cnyirui/git/projects/coin-vpn/docs/md-full-inventory-2026-03-01.tsv
- 业务清单：
  - /Users/cnyirui/git/projects/coin-vpn/docs/md-business-inventory-2026-03-01.tsv

## 项目进度总结
- 当前处于发布后稳定化阶段：NeutralNet v6 设计对齐、多轮回归、线上接口验证已形成证据，近期重点偏向同步一致性与持续 soak 观测。
- 需求/目标要点（来自 docs/requirements.md）：
- - UI baseline: https://v6.residential-agent.com
- - Prototype source: /Users/cnyirui/git/projects/coin-vpn/kimi-3d-v3-多国语言版本
- - Existing implementation base: /Users/cnyirui/git/projects/coin-vpn/kimi-3d-v2/app
- - Backend nesting: already online under v6 /api.
- - If page exists but code does not: must add.
- - If code exists but page does not: delete or mark legacy.
- - If page conflicts with requirements text: page wins, but record conflicts.
- - Merge multilingual prototype capability (v3) into running v6 frontend.
- 最近开发/运行记录摘录（用于判断当前阶段）：

```text
# Development Log (Canonical)

## 2026-03-01 12:26:41 CST
- Bootstrapped project memory script for this session.
- Extracted v3 multilingual prototype zip and diffed against running v2 app.
- Merged multilingual resources and language switch UI into v2 app:
  - i18n resource index
  - locales for ar/de/es/fr/hi/it/ja/ko/pt/ru
  - navigation language menu updates (desktop + mobile)
- Kept API-backed dashboard behavior from v2 to preserve backend nested integration.
- Upgraded regression script to support split-origin/same-origin and explicit user/block simulation payloads.
- Deployed updated frontend+backend bundle to v6 server and verified health.
- Executed local and server 4-round regressions with vpn node host simulation and wrote evidence under /doc/reports.

## 2026-03-01 13:39:23 CST (v3 prototype refresh)
- Re-based update source to /Users/cnyirui/git/projects/coin-vpn/kimi-3d-v3-多国语言版本/app.
- Synced latest i18n locales/index and navigation language UI into running app.
- Preserved API-backed console overview and backend nested integration.
- Deployed to v6 and executed 4-round online regression with vpn node host simulation.
```

## 配置/服务器信息汇总
- 提取口径：根目录 md + doc/ + docs/（去除依赖目录文档噪声）
- 参与提取文件数：27
- IP 列表（去重）：10.0.0.0, 127.0.0.1, 154.36.173.97, 154.37.208.72, 192.168.1.0, 75.40.140.25
- 域名列表（去重）：12factor.net, babeljs.io, config.dev, ethereum.org, lfs.cnyirui.cn, residential-agent.com, socket.io, terraform.dev, token.residential-agent.com, translate.googleapis.com, v5.residential-agent.com, v6.residential-agent.com
- 端口列表（去重）：443, 4173, 18110
- systemd 服务（去重）：token-neutralnet-core.service
- 关键路径（去重）：/Users/cnyirui/, /Users/cnyirui/coin-vpn, /Users/cnyirui/coin-vpn/codex, /Users/cnyirui/coin-vpn/kimi, /Users/cnyirui/git, /Users/cnyirui/git/key/server/new-project-domain.sh, /Users/cnyirui/git/key/server/projects/20260228-002701-coin-vpn-token.md, /Users/cnyirui/git/projects, /Users/cnyirui/git/projects/, /Users/cnyirui/git/projects/coin-vpn, /Users/cnyirui/git/projects/coin-vpn., /Users/cnyirui/git/projects/coin-vpn/, /Users/cnyirui/git/projects/coin-vpn/codex, /Users/cnyirui/git/projects/coin-vpn/doc/PROJECT_SUMMARY.md, /Users/cnyirui/git/projects/coin-vpn/doc/reports/v6-4round-regression-20260228T142503.json, /Users/cnyirui/git/projects/coin-vpn/doc/reports/v6-4round-regression-20260228T142503.md, /Users/cnyirui/git/projects/coin-vpn/doc/reports/v6-4round-regression-20260301T042355-local.json, /Users/cnyirui/git/projects/coin-vpn/doc/reports/v6-4round-regression-20260301T042355-local.md, /Users/cnyirui/git/projects/coin-vpn/doc/reports/v6-4round-regression-20260301T042510-server-postdeploy.json, /Users/cnyirui/git/projects/coin-vpn/doc/reports/v6-4round-regression-20260301T042510-server-postdeploy.md

## 结论
- 已按逐个项目完成本项目全量 MD 读取、进度总结与配置/服务器信息提取。
- 本记录已写入 coin-vpn/docs，后续增量更新可在该文件追加新日期章节。
