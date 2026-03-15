variable "region" {
  description = "阿里云区域"
  type        = string
  default     = "cn-hangzhou"
}

variable "zone" {
  description = "可用区"
  type        = string
  default     = "cn-hangzhou-h"
}

variable "instance_type" {
  description = "ECS 实例规格"
  type        = string
  default     = "ecs.g9i.large"
}

variable "image_id" {
  description = "系统镜像 ID (Alibaba Cloud Linux 3)"
  type        = string
  default     = "aliyun_3_x64_20G_alibase_20240819.vhd"
}

variable "system_disk_size" {
  description = "系统盘大小 (GB)"
  type        = number
  default     = 40
}

variable "data_disk_size" {
  description = "数据盘大小 (GB), 用于 IO 压测"
  type        = number
  default     = 100
}

variable "vpc_cidr" {
  description = "VPC CIDR 块"
  type        = string
  default     = "172.16.0.0/16"
}

variable "vswitch_cidr" {
  description = "VSwitch CIDR 块"
  type        = string
  default     = "172.16.0.0/24"
}

variable "key_pair_name" {
  description = "SSH 密钥对名称（留空则使用 password）"
  type        = string
  default     = ""
}

variable "password" {
  description = "ECS 实例密码 (可选，与 key_pair 二选一)"
  type        = string
  default     = ""
  sensitive   = true
}

variable "project_name" {
  description = "项目名称，用于资源命名"
  type        = string
  default     = "stress-test"
}
