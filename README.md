# 云环境性能测试平台

在阿里云 ECS 上搭建的 Web 服务性能测试平台，用于测试云环境存储/网络/计算的规格上限。

## 架构

```
                    ┌──────────────────┐
                    │   wrk 压测客户端   │
                    └────────┬─────────┘
                             │
                    ┌────────▼─────────┐
                    │   前端机 (Nginx)   │
                    │  ecs.g9i.large    │
                    └────────┬─────────┘
                             │
              ┌──────────────┴──────────────┐
              │                             │
     ┌────────▼─────────┐         ┌────────▼─────────┐
     │   后端机 1        │         │   后端机 2        │
     │  FastAPI :8000   │         │  FastAPI :8000   │
     │  ecs.g9i.large   │         │  ecs.g9i.large   │
     └──────────────────┘         └──────────────────┘
```

## 目标指标

| 维度 | 指标 | 突发上限 |
|------|------|----------|
| 网络 | 带宽 | 15 Gbps |
| 网络 | PPS | 100 万 |
| 存储 | IOPS | 20 万 |
| 存储 | 带宽 | 10 Gbps |
| 计算 | CPU | 100% |

## 快速开始

### 1. 配置 Terraform

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
# 编辑 terraform.tfvars，填入你的配置
```

### 2. 创建基础设施

```bash
terraform init
terraform apply
```

### 3. 执行压测

SSH 登录前端机后：

```bash
# 网络密集型 - 高带宽
./scripts/run_stress.sh net-bandwidth 60 8 200

# 网络密集型 - 高 PPS
./scripts/run_stress.sh net-pps 60 8 500

# 存储密集型 - 高 IOPS
./scripts/run_stress.sh io-iops 60 4 100

# 计算密集型
./scripts/run_stress.sh compute-hash 60 4 50
```

### 4. 清理环境

```bash
terraform destroy
```

## 项目结构

```
├── docs/plans/           # 设计文档
├── terraform/            # 基础设施代码
│   ├── main.tf
│   ├── variables.tf
│   ├── vpc.tf
│   ├── ecs_frontend.tf
│   ├── ecs_backend.tf
│   ├── outputs.tf
│   └── cloud-init/       # 初始化脚本
├── stress-server/        # 后端服务
│   ├── app/
│   │   ├── main.py
│   │   └── routers/
│   └── requirements.txt
├── nginx/                # Nginx 配置
├── scripts/              # 运维脚本
│   ├── deploy.sh
│   ├── cleanup.sh
│   └── run_stress.sh
└── wrk-scripts/          # wrk Lua 脚本
```

## API 接口

| 端点 | 方法 | 说明 |
|------|------|------|
| `/api/health` | GET | 健康检查 |
| `/api/stress/io` | POST | 存储密集型压测 |
| `/api/stress/network` | GET | 网络密集型压测 |
| `/api/stress/compute` | POST | 计算密集型压测 |

### 存储密集型 (io-iops)

**参数说明 (JSON Body):**
- `block_size`: 块大小 (bytes)。范围：512 - 1048576，默认值：4096。
- `count`: 读写次数。范围：1 - 100000，默认值：1000。
- `mode`: 读写模式。可选值：`randread` (随机读，高 IOPS 测试常用), `randwrite`, `seqread`, `seqwrite`。默认值：`randread`。

```bash
curl -X POST http://localhost/api/stress/io \
  -H "Content-Type: application/json" \
  -d '{"block_size": 4096, "count": 1000, "mode": "randread"}'
```

### 网络密集型 (net-bandwidth / net-pps)

**参数说明 (Query Params):**
- `size`: 响应大小 (bytes)。范围：1 - 104857600 (100MB)，默认值：1048576 (1MB)。
  - 对于 `net-bandwidth` (高带宽场景)，建议设置为 10485760 (10MB)。
  - 对于 `net-pps` (高 PPS 场景)，建议设置为 1024 (1KB)。

```bash
# 10MB payload (net-bandwidth)
curl "http://8.130.11.0/api/stress/network?size=10485760" -o /dev/null

# 1KB payload (net-pps)
curl "http://8.130.11.0/api/stress/network?size=1024" -o /dev/null
```

### 计算密集型 (compute-hash)

**参数说明 (JSON Body):**
- `task`: 计算任务类型。可选值：`hash` (SHA256哈希计算), `compress` (gzip压缩), `prime` (质数计算), `matrix` (矩阵乘法)。对于 `compute-hash` 使用 `hash`。默认值：`hash`。
- `iterations`: 迭代次数。范围：1 - 1000000，默认值：10000。

```bash
curl -X POST http://8.130.11.0/api/stress/compute \
  -H "Content-Type: application/json" \
  -d '{"task": "hash", "iterations": 10000}'
```

## 监控

- **云监控**: 阿里云云监控自动采集 CPU、内存、磁盘、网络指标
- **SLS 日志**: Nginx 访问日志 + 应用日志

## 本地开发

```bash
cd stress-server
python3 -m venv venv
source venv/bin/activate
pip install -r requirements.txt

# 创建测试文件
dd if=/dev/zero of=/tmp/testfile bs=1M count=100

# 启动服务
IO_TEST_FILE=/tmp/testfile uvicorn app.main:app --reload --port 8000
```

## License

MIT
