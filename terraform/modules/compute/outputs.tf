output "instance_ids" {
  description = "Instance IDs"
  value       = aws_instance.web[*].id
}

output "instance_ips" {
  description = "Instance public IPs"
  value       = aws_instance.web[*].public_ip
}

output "load_balancer_dns" {
  description = "Load balancer DNS name"
  value       = length(aws_instance.web) > 0 ? aws_instance.web[0].public_ip : ""
}
