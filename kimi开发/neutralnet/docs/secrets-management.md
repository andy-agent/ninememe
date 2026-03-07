# NeutralNet Secrets Management
# Secrets管理规范

## 概述

本文档定义了NeutralNet项目中敏感信息（Secrets）的管理规范，确保凭证、密钥等敏感数据的安全存储和使用。

## 管理原则

### 1. 分层管理

| 环境 | 管理方式 | 存储位置 |
|------|----------|----------|
| 本地开发 | 环境变量文件 | `.env` (gitignore) |
| CI/CD | GitHub Secrets | Repository Settings |
| Staging | AWS Secrets Manager | `/neutralnet/staging/*` |
| Production | AWS Secrets Manager + HashiCorp Vault | `/neutralnet/prod/*` |

### 2. 安全原则

- **禁止硬编码**: 任何敏感信息不得直接写入代码
- **最小权限**: 每个服务只获取其必需的凭证
- **定期轮换**: 生产环境密钥每90天轮换一次
- **审计追踪**: 所有密钥访问必须记录审计日志
- **加密传输**: 所有敏感数据传输必须使用TLS

## Secrets分类

### P0 - 最高机密

- 数据库主密码
- 生产环境JWT签名密钥
- TLS私钥
- AWS根凭证

**管理要求**: 
- 使用Vault或AWS Secrets Manager
- 多因素认证访问
- 实时访问审计

### P1 - 高机密

- API密钥
- 第三方服务凭证
- 监控告警webhook
- 容器仓库凭证

**管理要求**:
- 加密存储
- 定期轮换
- 访问日志记录

### P2 - 普通机密

- 非生产环境数据库密码
- 开发环境配置
- 内部服务通信密钥

**管理要求**:
- 环境变量或配置文件
- 版本控制排除

## 操作流程

### 添加新Secret

```bash
# 1. 生成本地.env文件
cp .env.example .env
# 编辑.env文件填入实际值

# 2. 添加到CI/CD Secrets (GitHub)
# 访问: Settings > Secrets and variables > Actions

# 3. 添加到AWS Secrets Manager (生产环境)
aws secretsmanager create-secret \
  --name /neutralnet/prod/db/password \
  --secret-string "your-secret-value" \
  --tags Key=Environment,Value=prod
```

### 密钥轮换

```bash
# 1. 生成新密钥
NEW_PASSWORD=$(openssl rand -base64 32)

# 2. 更新Secrets Manager
aws secretsmanager put-secret-value \
  --secret-id /neutralnet/prod/db/password \
  --secret-string "$NEW_PASSWORD"

# 3. 触发滚动更新
kubectl rollout restart deployment/postgres -n neutralnet

# 4. 验证新密钥生效
kubectl exec -it deploy/postgres -- psql -U neutralnet -c "SELECT 1"
```

### 紧急密钥撤销

```bash
# 1. 立即禁用受影响的密钥
aws secretsmanager delete-secret \
  --secret-id /neutralnet/prod/compromised-key \
  --force-delete-without-recovery

# 2. 生成新密钥并部署
./scripts/rotate-secrets.sh --environment prod --service all

# 3. 通知团队
# 发送Slack通知 + PagerDuty告警
```

## Kubernetes Secrets

### 创建Secret

```bash
# 从字面量创建
kubectl create secret generic db-credentials \
  --from-literal=username=neutralnet \
  --from-literal=password='your-password' \
  -n neutralnet

# 从文件创建
kubectl create secret tls tls-cert \
  --cert=path/to/tls.crt \
  --key=path/to/tls.key \
  -n neutralnet
```

### 在Pod中使用

```yaml
apiVersion: v1
kind: Pod
spec:
  containers:
  - name: app
    env:
    - name: DB_PASSWORD
      valueFrom:
        secretKeyRef:
          name: db-credentials
          key: password
    volumeMounts:
    - name: tls-certs
      mountPath: /app/certs
      readOnly: true
  volumes:
  - name: tls-certs
    secret:
      secretName: tls-cert
```

## 审计与监控

### 访问日志

所有Secrets访问必须记录：
- 访问时间
- 访问者身份
- 访问的Secret名称
- 访问目的

### 告警规则

```yaml
# 异常访问告警
- alert: SecretsAbnormalAccess
  expr: increase(secrets_access_total[1h]) > 100
  labels:
    severity: p1
  annotations:
    summary: "Abnormal secrets access detected"
```

## 合规要求

- **SOC 2**: 密钥轮换记录保存3年
- **GDPR**: 个人数据加密存储
- **PCI DSS**: 支付相关密钥HSM保护

## 责任矩阵

| 角色 | 职责 |
|------|------|
| SRE Team | 密钥轮换、访问控制 |
| Security Team | 安全审计、合规检查 |
| Developers | 正确使用Secrets API |
| DevOps | CI/CD Secrets管理 |

## 相关文档

- [AWS Secrets Manager文档](https://docs.aws.amazon.com/secretsmanager/)
- [Kubernetes Secrets文档](https://kubernetes.io/docs/concepts/configuration/secret/)
- [HashiCorp Vault文档](https://www.vaultproject.io/docs)
