output "frontend_public_ip" {
  description = "前端机公网 IP"
  value       = alicloud_eip_address.frontend.ip_address
}

output "frontend_private_ip" {
  description = "前端机内网 IP"
  value       = alicloud_instance.frontend.private_ip
}

output "backend_private_ips" {
  description = "后端机内网 IP 列表"
  value       = [for instance in alicloud_instance.backend : instance.private_ip]
}

output "stress_test_url" {
  description = "压测入口 URL"
  value       = "http://${alicloud_eip_address.frontend.ip_address}"
}

output "ssh_command" {
  description = "SSH 登录命令"
  value       = "ssh root@${alicloud_eip_address.frontend.ip_address}"
}

output "health_check_url" {
  description = "健康检查 URL"
  value       = "http://${alicloud_eip_address.frontend.ip_address}/api/health"
}
