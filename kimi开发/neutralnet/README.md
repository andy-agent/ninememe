# NeutralNet v23.0

跨主权区AI服务基础设施

## 架构

- **Data Plane**: Relay/Exit/SHA
- **Control Plane**: Registry/Router/Policy/Reputation
- **Economic Plane**: Ledger/Settlement/Risk Pool
- **Ops Plane**: Telemetry/Circuit Breaker/Audit

## 快速开始

```bash
# 启动本地环境
docker-compose up -d

# 运行测试
pytest tests/

# 启动API
python main.py
```

## API文档

- 发现: POST /v1/sessions/discover
- 握手: POST /v1/sessions/handshake
- 调用: POST /v1/sessions/{id}/invoke
- 关闭: POST /v1/sessions/{id}/close
- 账本: GET /v1/ledger/{client_id}
- 申诉: POST /v1/appeals

## 开发

```bash
# 安装依赖
pip install -r requirements.txt

# 运行单元测试
pytest tests/unit/

# 运行集成测试
pytest tests/integration/
```
