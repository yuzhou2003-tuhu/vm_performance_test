terraform {
  required_version = ">= 1.0"
  
  required_providers {
    alicloud = {
      source  = "aliyun/alicloud"
      version = ">= 1.200.0"
    }
  }
}

provider "alicloud" {
  region = var.region
}

locals {
  tags = {
    Project     = var.project_name
    Environment = "stress-test"
    ManagedBy   = "terraform"
  }
}
