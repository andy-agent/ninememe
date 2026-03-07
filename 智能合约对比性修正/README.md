# 智能合约对比性修正：Multi-Agent 合约融合流水线

本目录实现了一个可执行的 5-Agent 交叉审计与融合流水线，对比：

- Contract_A: `/Users/cnyirui/git/projects/coin-vpn/智能合约`
- Contract_B: `/Users/cnyirui/git/projects/coin-vpn/智能合约-gpt-pro`

## Agents

1. ParserAgent: Solidity 代码提取 + 统一 JSON-AST + 语义标签
2. SecurityAuditAgent: 双红队对抗审计（函数级评分 + 攻击伪代码）
3. ArchitectureDiffAgent: 架构差异 + Gas 估算 + 决策规则
4. SynthesizerAgent: 生成融合版 Contract_C 与交付工件
5. FormalVerifierAgent: Certora 规范 + 不变量覆盖 + 证明草图

## 运行

```bash
python3 pipeline/run_pipeline.py \
  --contract-a ../智能合约 \
  --contract-b ../智能合约-gpt-pro \
  --out .
```

## 产物

- `normalized/contract_a_ast.json`
- `normalized/contract_b_ast.json`
- `normalized/semantic_diff.json`
- `security/red_team_report.json`
- `architecture/architecture_gas_report.json`
- `architecture/fusion_decision_log.md`
- `final/Final_Contract.sol`
- `final/Audit_Report.md`
- `final/Test_Suite.t.sol`
- `final/Deployment_Script.s.sol`
- `formal/FusionRules.spec`
- `formal/Invariant_Coverage.json`
- `formal/Proof_Sketch.md`

## Prompt Templates

- `pipeline/prompts/01_parser_agent.md`
- `pipeline/prompts/02_security_agent.md`
- `pipeline/prompts/03_architecture_gas_agent.md`
- `pipeline/prompts/04_formal_verifier_agent.md`
- `pipeline/prompts/05_synthesizer_agent.md`
