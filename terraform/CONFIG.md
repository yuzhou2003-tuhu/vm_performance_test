# Terraform 待配置清单

运行 `terraform plan` 或 `terraform apply` 前，请确认以下内容已配置。

---

## 1. 阿里云账号凭证（必配）

Terraform 需要阿里云 AccessKey 才能创建资源。任选一种方式：

**方式 A：环境变量（推荐）**

```bash
export ALICLOUD_ACCESS_KEY_ID="你的AccessKeyId"
export ALICLOUD_SECRET_ACCESS_KEY="你的AccessKeySecret"
```

**方式 B：配置文件**

```bash
# 安装 aliyun CLI 后
aliyun configure
# 会生成 ~/.aliyun/config.json，Terraform 会读取
```

获取 AccessKey：阿里云控制台 → 右上角头像 → AccessKey 管理 → 创建 AccessKey。

---

## 2. SSH 登录方式（二选一，必配）

### 选项 A：使用密钥对

1. 在阿里云控制台创建密钥对：  
   **ECS → 密钥对 → 创建密钥对**，下载 `.pem` 并保存。
2. 在 `terraform.tfvars` 中填写该密钥对名称（不是文件名）：

```hcl
key_pair_name = "你创建的密钥对名称"
# password 留空或注释掉
```

### 选项 B：使用密码

在 `terraform.tfvars` 中：

```hcl
key_pair_name = ""   # 必须设为空字符串
password      = "YourSecurePassword123!"   # 8~30 位，需含大小写+数字
```

---

## 3. 当前 terraform.tfvars 中需要改动的项

| 配置项 | 当前值 | 说明 |
|--------|--------|------|
| `key_pair_name` | `"your-key-pair-name"` | 改为你在控制台创建的**密钥对名称**，或改为 `""` 并设置 `password` |
| `password` | 未设置 | 若不用密钥对，取消注释并填写 8~30 位密码 |

**若保持 `key_pair_name = "your-key-pair-name"` 且该密钥对不存在，会报错：密钥对不存在。**

---

## 4. 可选：镜像与地域

| 配置项 | 默认值 | 说明 |
|--------|--------|------|
| `region` | `cn-hangzhou` | 地域，按需修改 |
| `zone` | `cn-hangzhou-h` | 可用区，需属于上面 region |
| `image_id` | 见 variables.tf | 若报错「镜像不存在」，到控制台 ECS → 镜像 → 公共镜像，选「Alibaba Cloud Linux 3」复制镜像 ID 到 `terraform.tfvars` 并增加变量 |

---

## 5. 自检命令

```bash
# 1. 检查凭证是否生效（需先安装 aliyun CLI）
aliyun ecs DescribeRegions

# 2. 进入 terraform 目录
cd terraform

# 3. 初始化
terraform init

# 4. 预览（这里会暴露所有未配置/错误）
terraform plan
```

常见报错与对应配置：

| 报错关键词 | 原因 | 处理 |
|------------|------|------|
| `Error acquiring the state lock` | 状态锁 | 其他终端正在运行 terraform，或执行 `terraform force-unlock <LOCK_ID>` |
| `InvalidAccessKeyId.NotFound` | 未配置或填错 AccessKey | 配置第 1 步 |
| `InvalidKeyPair.NotFound` | 密钥对不存在 | 配置第 2 步，使用真实密钥对名称或改用密码 |
| `InvalidRegionId` | 地域 ID 错误 | 检查 `region` / `zone` |
| `InvalidImageId.NotFound` | 镜像在该地域不存在 | 在控制台查该地域可用镜像 ID，覆盖 `image_id` |
