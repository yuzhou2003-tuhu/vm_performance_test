# 云环境性能测试平台设计文档

**日期**: 2026-02-20  
**状态**: 已确认

## 1. 背景与目标

在阿里云 ECS 上搭建一个可实际运行的 Web 服务，用于云环境性能测试，能够触达存储/网络/计算的规格突发上限。

### 目标指标（ecs.g9i.large 突发上限）

| 维度 | 指标 | 突发上限 |
|------|------|----------|
| 网络 | 带宽 | 15 Gbps |
| 网络 | PPS | 100 万 |
| 存储 | IOPS | 20 万 |
| 存储 | 带宽 | 10 Gbps |
| 计算 | CPU | 100% |

## 2. 技术选型

| 组件 | 选型 | 理由 |
|------|------|------|
| 后端框架 | FastAPI + Uvicorn | 异步高性能，开发效率高 |
| 前端代理 | Nginx | 成熟稳定，负载均衡 |
| 压测工具 | wrk | 轻量高效，支持 Lua 脚本 |
| 监控 | 阿里云云监控 + SLS | 免运维，自动采集 |
| 部署 | Terraform + cloud-init | 全自动化一键拉起 |

## 3. 整体架构

```
                        ┌─────────────────────────┐
                        │     wrk 压测客户端       │
                        │   (部署在前端机上)       │
                        └───────────┬─────────────┘
                                    │ HTTP
                                    ▼
┌───────────────────────────────────────────────────────────────────┐
│                 前端机 (ecs.g9i.large × 1)                        │
│  - Nginx (反向代理 + 负载均衡)                                    │
│  - wrk (压测客户端)                                               │
│  - 云监控 Agent                                                   │
└───────────────────────────────────────────────────────────────────┘
                                    │
                    ┌───────────────┴───────────────┐
                    ▼                               ▼
┌─────────────────────────────────┐ ┌─────────────────────────────────┐
│   后端机 1 (ecs.g9i.large)       │ │   后端机 2 (ecs.g9i.large)       │
│  - FastAPI + Uvicorn :8000      │ │  - FastAPI + Uvicorn :8000      │
│  - ESSD 云盘 (IO 压测)           │ │  - ESSD 云盘 (IO 压测)           │
│  - 云监控 Agent + SLS Agent     │ │  - 云监控 Agent + SLS Agent     │
└─────────────────────────────────┘ └─────────────────────────────────┘
```

## 4. API 设计

| 端点 | 方法 | 场景 | 参数 |
|------|------|------|------|
| `/api/health` | GET | - | - |
| `/api/stress/io` | POST | 存储密集型 | `block_size`, `count`, `mode` |
| `/api/stress/network` | GET | 网络密集型 | `size` |
| `/api/stress/compute` | POST | 计算密集型 | `task`, `iterations` |

### 4.1 存储密集型 `/api/stress/io`

- 使用 Direct I/O (O_DIRECT) 绕过 OS 缓存
- 支持模式: randread / randwrite / seqread / seqwrite
- 返回: IOPS, 吞吐量, 延迟

### 4.2 网络密集型 `/api/stress/network`

- 返回指定大小的 payload
- 高带宽: size=10MB
- 高 PPS: size=1KB

### 4.3 计算密集型 `/api/stress/compute`

- 任务类型: hash / compress / prime / matrix
- 返回: 执行时间, CPU 使用率

## 5. 压测场景

| 场景 | wrk 参数 | 目标 |
|------|----------|------|
| 存储-高 IOPS | `-t4 -c100` + 4KB 块 | IOPS 20万 |
| 存储-高带宽 | `-t4 -c50` + 1MB 块 | 带宽 10Gbps |
| 网络-高带宽 | `-t8 -c200` + 10MB payload | 带宽 15Gbps |
| 网络-高 PPS | `-t8 -c500` + 1KB payload | PPS 100万 |
| 计算-CPU | `-t4 -c50` + hash 任务 | CPU 100% |

## 6. 部署架构

### Terraform 资源

| 资源 | 数量 | 说明 |
|------|------|------|
| VPC | 1 | 专用网络 |
| VSwitch | 1 | 子网 |
| 安全组 | 1 | 开放 22, 80, 8000 |
| ECS 前端 | 1 | nginx + wrk |
| ECS 后端 | 2 | FastAPI 服务 |
| ESSD 云盘 | 2 | IO 压测用 |

### 一键命令

```bash
# 创建
terraform apply

# 销毁
terraform destroy
```

## 7. 监控

- **阿里云云监控**: CPU, 内存, 磁盘, 网络自动采集
- **SLS 日志**: Nginx 访问日志, 应用日志

## 8. 目录结构

```
├── docs/plans/           # 设计文档
├── terraform/            # 基础设施代码
├── stress-server/        # 后端服务
├── nginx/                # Nginx 配置
├── scripts/              # 运维脚本
├── wrk-scripts/          # wrk Lua 脚本
└── README.md
```
