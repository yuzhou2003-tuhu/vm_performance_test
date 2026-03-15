resource "alicloud_instance" "backend" {
  count = 2
  
  instance_name        = "${var.project_name}-backend-${count.index + 1}"
  instance_type        = var.instance_type
  image_id             = var.image_id
  security_groups      = [alicloud_security_group.main.id]
  vswitch_id           = alicloud_vswitch.main.id
  
  system_disk_category = "cloud_essd"
  system_disk_size     = var.system_disk_size
  
  key_name = var.key_pair_name != "" ? var.key_pair_name : null
  password = (var.key_pair_name == "" && var.password != "") ? var.password : null
  
  user_data = base64encode(file("${path.module}/cloud-init/backend.yaml"))
  
  tags = merge(local.tags, {
    Role  = "backend"
    Index = count.index + 1
  })
}

resource "alicloud_disk" "backend_data" {
  count = 2
  
  disk_name         = "${var.project_name}-backend-data-${count.index + 1}"
  category          = "cloud_essd"
  size              = var.data_disk_size
  zone_id           = var.zone
  performance_level = "PL1"
  
  tags = merge(local.tags, {
    Role = "backend-data"
  })
}

resource "alicloud_disk_attachment" "backend_data" {
  count = 2
  
  disk_id     = alicloud_disk.backend_data[count.index].id
  instance_id = alicloud_instance.backend[count.index].id
}
