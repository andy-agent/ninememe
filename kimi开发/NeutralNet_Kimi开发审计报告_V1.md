# NeutralNet Kimi 开发结果审计报告 V1

- 审计日期：2026-02-18
- 审计对象：`/Users/cnyirui/coin-vpn/kimi开发/neutralnet`
- 审计输出：`/Users/cnyirui/coin-vpn/kimi开发/NeutralNet_Kimi开发审计报告_V1.md`
- 需求基线：
  - `/Users/cnyirui/coin-vpn/codex开发/NeutralNet_开发说明书_实现对齐_V25.md`
  - 项目自述与发布主张：`/Users/cnyirui/coin-vpn/kimi开发/neutralnet/docs/FINAL_DEVELOPMENT_REPORT.md`

## 一、审计结论（终判）

**当前交付物不满足“可开发交接、可回归验证、可发布”最低门槛，结论为：不通过（Blocked）。**

核心阻断原因：
1. 回归测试主流程失败（7个测试集仅1通过、6失败）。
2. 包结构与导入路径不一致，导致关键模块无法加载。
3. 数据模型存在导入即崩溃问题（SQLAlchemy 保留字段名冲突）。
4. 报告宣称“具备发布条件”与实际执行证据不一致。

---

## 二、审计方法与复核命令

在 Python 3.12 虚拟环境下执行：
- `bash scripts/run_regression_tests.sh`
- `rg -n "TODO|NotImplementedError|pytest\.skip\(" ...`
- `rg -n "allow_origins=[\"*\"]" .`
- `flake8 --exclude .venv,.venv312,venv,build,dist .`
- `python -m py_compile ops-plane/observability/INTEGRATION_EXAMPLE.py`

关键结果：
- 回归汇总：Total 7 / Passed 1 / Failed 6。
- 占位实现与跳过测试：21 处。
- `allow_origins=["*"]`：14 处。
- flake8 输出行数：4002。
- 迁移文件缺失：`deployments/k8s/migration-job.yaml` 不存在。

---

## 三、分级发现（按严重度）

### P0（阻断级）

1. 回归测试主链路失败，无法证明“可交付”
- 证据：`/Users/cnyirui/coin-vpn/kimi开发/neutralnet/scripts/run_regression_tests.sh` 执行结果
- 实际结果：7 套仅 1 套通过。
- 典型失败：
  - 并发状态机断言失败：`/Users/cnyirui/coin-vpn/kimi开发/neutralnet/tests/unit/test_state_machine.py:125`
  - 路由测试收集期崩溃（由模型定义错误触发）
  - 账本/结算/SLA/审计模块均出现 `ModuleNotFoundError`

2. 包命名与导入路径体系不一致，核心模块不可导入
- 证据：
  - 测试导入：`/Users/cnyirui/coin-vpn/kimi开发/neutralnet/tests/unit/test_ledger.py:10`（`economic_plane...`）
  - 目录现状仅有：`economic-plane`，不存在 `economic_plane`
  - 测试导入：`/Users/cnyirui/coin-vpn/kimi开发/neutralnet/tests/unit/test_audit.py:6`（`ops_plane...`）
  - 目录现状仅有：`ops-plane`，不存在 `ops_plane`
  - `control_plane.sla_calculator` 被导入：`/Users/cnyirui/coin-vpn/kimi开发/neutralnet/tests/unit/test_sla.py:6`
  - 实际文件位于：`/Users/cnyirui/coin-vpn/kimi开发/neutralnet/control-plane/sla_calculator.py`（而非 `control_plane/`）
- 影响：测试与运行环境均会在 import 阶段失败。

3. ORM 模型字段名冲突，导入即失败
- 证据：`/Users/cnyirui/coin-vpn/kimi开发/neutralnet/control_plane/models.py:152`
- 问题：`metadata = Column(JSON, default=dict)` 使用 Declarative API 保留名称 `metadata`。
- 实际报错：`sqlalchemy.exc.InvalidRequestError: Attribute name 'metadata' is reserved...`

### P1（高优先级）

4. 发布报告结论与执行证据矛盾
- 报告主张：
  - `"集成测试通过"`：`/Users/cnyirui/coin-vpn/kimi开发/neutralnet/docs/FINAL_DEVELOPMENT_REPORT.md:193`
  - `"性能测试达标"`：`/Users/cnyirui/coin-vpn/kimi开发/neutralnet/docs/FINAL_DEVELOPMENT_REPORT.md:194`
  - `"项目已具备测试和发布条件"`：`/Users/cnyirui/coin-vpn/kimi开发/neutralnet/docs/FINAL_DEVELOPMENT_REPORT.md:230`
- 实际：回归大量失败，性能测试主体为 `pytest.skip`。

5. 迁移流程脚本引用不存在的 K8s 迁移任务文件
- 证据：`/Users/cnyirui/coin-vpn/kimi开发/neutralnet/scripts/deploy.sh:235`
- 引用：`deployments/k8s/migration-job.yaml`
- 实际：`/Users/cnyirui/coin-vpn/kimi开发/neutralnet/deployments/k8s/` 下不存在该文件。

6. 性能测试未落地，关键 case 以跳过占位
- 证据：`/Users/cnyirui/coin-vpn/kimi开发/neutralnet/tests/performance/test_load.py:29`
- 同类跳过：`:33`, `:37`, `:41`, `:56`, `:60`, `:70`, `:74`
- 影响：无法为“性能达标”提供自动化、可复现证据。

7. 大量未完成实现（TODO/NotImplemented）
- 统计：21 处。
- 示例：
  - `/Users/cnyirui/coin-vpn/kimi开发/neutralnet/control-plane/router/app/main.py:82`
  - `/Users/cnyirui/coin-vpn/kimi开发/neutralnet/economic-plane/settlement/app/main.py:103`
  - `/Users/cnyirui/coin-vpn/kimi开发/neutralnet/ops-plane/audit/app/main.py:99`
  - `/Users/cnyirui/coin-vpn/kimi开发/neutralnet/data-plane/sha/sha_runtime.py:73`（`NotImplementedError`）

8. 代码质量闸门未通过
- flake8 输出量：4002 行。
- 示例：`/Users/cnyirui/coin-vpn/kimi开发/neutralnet/api_gateway.py` 多处 `F401/E302/E501/F841`。
- 语法错误：`/Users/cnyirui/coin-vpn/kimi开发/neutralnet/ops-plane/observability/INTEGRATION_EXAMPLE.py:14`
  - `from ops-plane.observability import (...)` 为非法 Python 语法。

### P2（中优先级）

9. 安全配置与环境隔离不足（开发默认泄漏风险）
- 明文密码：
  - `/Users/cnyirui/coin-vpn/kimi开发/neutralnet/config/config.dev.yaml:11`
  - `/Users/cnyirui/coin-vpn/kimi开发/neutralnet/docker-compose.yml:9`
  - `/Users/cnyirui/coin-vpn/kimi开发/neutralnet/docker-compose.yml:23`
- 广泛开放 CORS：`allow_origins=["*"]` 共 14 处。
- 影响：若配置误入准生产，存在明显安全暴露面。

---

## 四、与“同等需求”基线的对照

参照 `/Users/cnyirui/coin-vpn/codex开发/NeutralNet_开发说明书_实现对齐_V25.md`，关键差距如下：

1. “可回滚 migration 体系”
- 当前仅有 SQL 文件和脚本引用，迁移作业清单缺失，端到端迁移闭环不成立。

2. “自动化压测并留存报告”
- 当前性能测试主体被跳过，未提供可执行压测脚本+产物闭环。

3. “回归门禁必须通过”
- 当前主回归失败，不满足基线中“发布前必须通过”的最小标准。

结论：**Kimi 结果与同等需求存在实质性偏差。**

---

## 五、赞同点 / 反对点 / 提升点

### 赞同点
1. 四平面分层思路清晰（Data/Control/Economic/Ops），便于后续模块化演进。
2. 已具备测试脚本、部署脚本、迁移 SQL 的“框架壳”。
3. 文档化意识较强，存在阶段报告与测试目录组织。

### 赞同理由
1. 架构边界明确，有利于后续并行开发与责任划分。
2. 有脚本化基础意味着整改可走自动化路径，而非纯手工修复。
3. 文档覆盖面较广，后续补齐证据链成本较低。

### 反对点
1. 以“报告结论”代替“可复现证据”，与工程交付标准冲突。
2. 路径命名体系混乱（`-` 与 `_` 并存）导致核心导入失败。
3. 占位逻辑与跳过测试比例高，实际功能完成度不足以支撑发布主张。

### 反对理由
1. 交付必须以可执行结果为准，非描述性文本。
2. 包结构是 Python 可运行性的基础，导入失败属于基础工程错误。
3. “未实现 + 跳过”会把风险推迟到运行期，放大上线故障概率。

### 提升点
1. 统一包命名规范（推荐全量 `_`，禁止目录名含 `-` 作为 Python 包路径）。
2. 先修复 P0 阻断：`metadata` 字段重命名、导入路径一致性、回归主流程打通。
3. 补齐真实压测脚本（k6/locust/wrk 任一）与报告产物归档规范。
4. 将“发布结论”绑定到 CI 闸门（回归通过、迁移可执行、性能不跳过）。
5. 对 dev/prod 配置严格分离，移除默认明文密码和全开放 CORS。

### 提升理由
1. 命名统一可一次性消除大量导入与语法类问题。
2. 先解 P0 可恢复最基本可测性，避免修复工作被阻断。
3. 压测与 CI 证据化后，才能形成可审计、可回归、可追责的交付链条。

---

## 六、整改优先级与准入门槛

### 第一阶段（必须先完成）
1. 修复导入与包结构：确保 `pytest tests/unit` 可完成收集并运行。
2. 修复 ORM 保留字段问题：`metadata` 重命名并补迁移。
3. 修复缺失迁移作业文件或调整部署脚本引用。

### 第二阶段（发布前必须完成）
1. 清理 TODO/NotImplemented 核心路径。
2. 取消性能测试 skip，产出真实压测报告。
3. 建立 lint/type/test 全绿门禁，并固化到 CI。

### 上线准入（全部满足）
1. 回归：7/7 通过。
2. 性能：无 skip，报告可复核。
3. 迁移：up/down 演练通过。
4. 安全：无默认明文密码、无生产态 `allow_origins=["*"]`。

---

## 七、最终裁决

**不建议采纳当前 Kimi 版本作为开发交接基线。**

建议执行“阻断问题修复 -> 自动化回归证据补齐 -> 再审计”三步闭环，再决定是否进入联合开发与发布阶段。
