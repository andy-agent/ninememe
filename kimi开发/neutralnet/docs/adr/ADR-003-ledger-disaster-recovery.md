# ADR-003: Ledger Disaster Recovery Design

## Status
Accepted

## Context

Ledger服务管理NeutralNet的经济核心：
- 高频离链记账
- 日度净额结算
- 资金分账与风险池

账本数据丢失或不一致会导致：
- 资金损失
- 结算失败
- 信任危机

因此Ledger必须具备完善的容灾能力。

## Decision

### 1. WAL + 快照架构

```
┌─────────────────────────────────────────────────────────────┐
│                      Ledger Service                          │
│                                                              │
│  ┌──────────────┐    ┌──────────────┐    ┌──────────────┐  │
│  │   Memory     │    │   WAL File   │    │  Snapshot    │  │
│  │   State      │◄──►│   (增量)     │    │  (全量)      │  │
│  └──────────────┘    └──────────────┘    └──────────────┘  │
│         │                   │                   │           │
│         └───────────────────┴───────────────────┘           │
│                             │                               │
│                    ┌─────────▼──────────┐                   │
│                    │  PostgreSQL        │                   │
│                    │  (持久化存储)       │                   │
│                    └────────────────────┘                   │
└─────────────────────────────────────────────────────────────┘
                              │
                    ┌─────────▼──────────┐
                    │      S3            │
                    │  (异地备份)         │
                    └────────────────────┘
```

### 2. 写入流程

```go
type Ledger struct {
    state      *State
    wal        *WAL
    snapshotter *Snapshotter
    db         *sql.DB
}

func (l *Ledger) WriteEntry(entry *LedgerEntry) error {
    // 1. 写入WAL (顺序写，高性能)
    if err := l.wal.Append(entry); err != nil {
        return fmt.Errorf("wal append failed: %w", err)
    }
    
    // 2. 更新内存状态
    l.state.Apply(entry)
    
    // 3. 异步写入PostgreSQL
    go l.db.Save(entry)
    
    return nil
}
```

### 3. 快照机制

```go
func (l *Ledger) CreateSnapshot() (*Snapshot, error) {
    // 1. 暂停写入 (短暂)
    l.wal.Pause()
    defer l.wal.Resume()
    
    // 2. 获取当前序列号
    seqNum := l.wal.CurrentSequence()
    
    // 3. 序列化内存状态
    data, err := l.state.Serialize()
    if err != nil {
        return nil, err
    }
    
    // 4. 计算校验和
    checksum := sha256.Sum256(data)
    
    // 5. 写入快照文件
    snapshot := &Snapshot{
        SequenceNumber: seqNum,
        Data:          data,
        Checksum:      hex.EncodeToString(checksum[:]),
        CreatedAt:     time.Now(),
    }
    
    // 6. 上传S3
    if err := l.uploadToS3(snapshot); err != nil {
        return nil, err
    }
    
    return snapshot, nil
}
```

### 4. 恢复流程

```go
func (l *Ledger) Recover() error {
    log.Info("Starting ledger recovery...")
    
    // 1. 加载最新快照
    snapshot, err := l.loadLatestSnapshot()
    if err != nil {
        return fmt.Errorf("load snapshot failed: %w", err)
    }
    
    // 2. 验证快照
    if err := l.verifySnapshot(snapshot); err != nil {
        return fmt.Errorf("snapshot verification failed: %w", err)
    }
    
    // 3. 恢复内存状态
    if err := l.state.Deserialize(snapshot.Data); err != nil {
        return fmt.Errorf("state restore failed: %w", err)
    }
    
    // 4. 重放WAL
    entries, err := l.wal.ReadFrom(snapshot.SequenceNumber)
    if err != nil {
        return fmt.Errorf("wal read failed: %w", err)
    }
    
    for _, entry := range entries {
        if err := l.state.Apply(entry); err != nil {
            return fmt.Errorf("apply entry failed: %w", err)
        }
    }
    
    // 5. 验证一致性
    if err := l.verifyConsistency(); err != nil {
        return fmt.Errorf("consistency check failed: %w", err)
    }
    
    log.Info("Ledger recovery completed successfully")
    return nil
}
```

### 5. 备份策略

| 备份类型 | 频率 | 保留期 | 存储位置 |
|----------|------|--------|----------|
| WAL实时 | 持续 | 7天 | 本地 + S3 |
| 快照 | 30分钟 | 30天 | S3 |
| 全量备份 | 每日 | 90天 | S3 Glacier |

### 6. RTO/RPO目标

| 场景 | RTO | RPO |
|------|-----|-----|
| 单节点故障 | < 1分钟 | 0 |
| 可用区故障 | < 5分钟 | < 30秒 |
| 区域故障 | < 15分钟 | < 5分钟 |

## Consequences

### Positive

- 数据零丢失（RPO≈0）
- 快速恢复（RTO<15分钟）
- 可验证一致性
- 支持时间点恢复

### Negative

- 写入延迟增加（~1ms）
- 存储成本增加
- 恢复流程复杂
- 需要定期演练

## Disaster Recovery Runbook

### 场景1: 单节点故障

```bash
# 1. 检测故障
kubectl get pods -n neutralnet | grep ledger

# 2. 自动故障转移（已配置）
# Kubernetes会自动重启Pod

# 3. 验证恢复
./scripts/health-check.sh -e prod
```

### 场景2: 数据损坏

```bash
# 1. 停止服务
kubectl scale deployment ledger --replicas=0 -n neutralnet

# 2. 从快照恢复
./scripts/ledger-recover.sh --from-snapshot latest

# 3. 验证一致性
./scripts/verify-ledger.sh

# 4. 恢复服务
kubectl scale deployment ledger --replicas=3 -n neutralnet
```

### 场景3: 区域故障

```bash
# 1. 切换到灾备区域
kubectl config use-context neutralnet-dr

# 2. 从S3恢复数据
./scripts/ledger-recover.sh --from-s3 --region us-west-2

# 3. 启动服务
./scripts/deploy.sh -e prod-dr

# 4. 更新DNS指向灾备
```

## Recovery Testing

### 月度演练计划

| 周次 | 演练内容 | 负责人 |
|------|----------|--------|
| 1 | 单节点故障恢复 | SRE |
| 2 | WAL重放验证 | Backend |
| 3 | 快照恢复测试 | DBA |
| 4 | 完整DR演练 | SRE Team |

### 演练检查清单

- [ ] 备份完整性验证
- [ ] 恢复时间测量
- [ ] 数据一致性校验
- [ ] 服务可用性验证
- [ ] 文档更新

## Metrics

| 指标 | 目标 | 告警阈值 |
|------|------|----------|
| 恢复时间(RTO) | <15分钟 | >15分钟 P0 |
| 数据丢失(RPO) | <5分钟 | >5分钟 P0 |
| 快照年龄 | <1小时 | >2小时 P1 |
| WAL积压 | <1000条 | >5000条 P1 |
| 一致性检查 | 100% | <100% P0 |

## Related Decisions

- ADR-001: 部署架构
- ADR-002: Registry高可用
