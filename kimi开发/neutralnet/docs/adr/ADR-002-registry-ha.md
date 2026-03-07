# ADR-002: Registry High Availability Design

## Status
Accepted

## Context

Registry服务是NeutralNet的核心组件，负责：
- 节点注册与发现
- 健康状态维护
- 路由信息分发

Registry不可用会导致：
- 新会话无法建立
- 节点状态无法更新
- 路由决策失败

因此Registry必须实现高可用，不允许单点部署。

## Decision

### 1. 多副本架构

```
                    ┌─────────────┐
                    │   Client    │
                    └──────┬──────┘
                           │
                    ┌──────▼──────┐
                    │  Nginx LB   │
                    │ (Round Robin)│
                    └──────┬──────┘
                           │
           ┌───────────────┼───────────────┐
           │               │               │
    ┌──────▼──────┐ ┌──────▼──────┐ ┌──────▼──────┐
    │  Registry   │ │  Registry   │ │  Registry   │
    │   Node 1    │ │   Node 2    │ │   Node 3    │
    │  (Leader)   │ │  (Follower) │ │  (Follower) │
    └──────┬──────┘ └─────────────┘ └─────────────┘
           │
    ┌──────▼──────┐
    │   Redis     │
    │  (Cluster)  │
    └─────────────┘
```

### 2. 一致性模型

采用**最终一致性**模型：

- 写操作：路由到Leader节点
- 读操作：可路由到任意节点
- 同步延迟：< 100ms (同区)
- 冲突解决：最后写入获胜

### 3. 数据同步

```go
// 写操作流程
type RegistryNode struct {
    nodeID    string
    isLeader  bool
    redis     *RedisClient
}

func (r *RegistryNode) RegisterEndpoint(endpoint *Endpoint) error {
    // 1. 写入本地缓存
    r.localCache.Set(endpoint.ID, endpoint)
    
    // 2. 发布到Redis (Pub/Sub)
    err := r.redis.Publish("registry:updates", endpoint)
    if err != nil {
        return err
    }
    
    // 3. 持久化到PostgreSQL
    return r.db.Save(endpoint)
}

func (r *RegistryNode) SubscribeUpdates() {
    // 订阅Redis更新
    r.redis.Subscribe("registry:updates", func(msg *Message) {
        endpoint := ParseEndpoint(msg.Data)
        r.localCache.Set(endpoint.ID, endpoint)
    })
}
```

### 4. 健康检查与故障转移

```yaml
# Kubernetes探针配置
livenessProbe:
  httpGet:
    path: /health/live
    port: 8080
  initialDelaySeconds: 10
  periodSeconds: 10
  failureThreshold: 3

readinessProbe:
  httpGet:
    path: /health/ready
    port: 8080
  initialDelaySeconds: 5
  periodSeconds: 5
  failureThreshold: 3

startupProbe:
  httpGet:
    path: /health/startup
    port: 8080
  initialDelaySeconds: 5
  periodSeconds: 5
  failureThreshold: 30
```

### 5. 选举机制

使用Redis RedLock算法实现Leader选举：

```go
func (r *RegistryNode) ElectLeader() error {
    lock := r.redis.NewRedLock("registry:leader", 10*time.Second)
    
    for {
        err := lock.Lock()
        if err == nil {
            r.isLeader = true
            log.Info("Became leader")
            
            // 保持锁
            go r.maintainLeadership(lock)
            return nil
        }
        
        // 等待后重试
        time.Sleep(5 * time.Second)
    }
}
```

## Consequences

### Positive

- 无单点故障
- 读写分离提升性能
- 故障自动恢复
- 水平扩展能力

### Negative

- 数据一致性延迟
- 脑裂风险（需处理）
- 实现复杂度增加
- 需要Redis依赖

## Metrics

| 指标 | 目标 | 告警阈值 |
|------|------|----------|
| 可用性 | >99.9% | <99% P0 |
| 同步延迟 | <100ms | >200ms P1 |
| 节点数 | >=3 | <3 P0 |
| 选举时间 | <5s | >10s P1 |

## Implementation Checklist

- [x] 多副本部署配置
- [x] Redis集群集成
- [x] Leader选举机制
- [x] 健康探针配置
- [x] 负载均衡配置
- [ ] 脑裂检测
- [ ] 自动故障演练

## Related Decisions

- ADR-001: 部署架构
- ADR-003: 账本容灾
