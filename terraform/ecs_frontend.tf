resource "alicloud_instance" "frontend" {
  instance_name        = "${var.project_name}-frontend"
  instance_type        = var.instance_type
  image_id             = var.image_id
  security_groups      = [alicloud_security_group.main.id]
  vswitch_id           = alicloud_vswitch.main.id
  
  system_disk_category = "cloud_essd"
  system_disk_size     = var.system_disk_size

  # 二选一：密钥对 或 密码（至少填一个，否则 ECS 无法登录）
  key_name = var.key_pair_name != "" ? var.key_pair_name : null
  password = (var.key_pair_name == "" && var.password != "") ? var.password : null
  
  user_data = base64encode(templatefile("${path.module}/cloud-init/frontend.yaml", {
    backend_ips = [for instance in alicloud_instance.backend : instance.private_ip]
  }))
  
  tags = merge(local.tags, {
    Role = "frontend"
  })
}

resource "alicloud_eip_address" "frontend" {
  address_name         = "${var.project_name}-frontend-eip"
  bandwidth            = 200
  internet_charge_type = "PayByTraffic"
  payment_type         = "PayAsYouGo"
  tags                 = local.tags
}

resource "alicloud_eip_association" "frontend" {
  allocation_id = alicloud_eip_address.frontend.id
  instance_id   = alicloud_instance.frontend.id
  instance_type = "EcsInstance"
}
