output "vpc_id" {
  description = "VPC ID"
  value       = module.vpc.vpc_id
}

output "instance_ips" {
  description = "Public IP addresses of instances"
  value       = module.compute.instance_ips
}

output "instance_ids" {
  description = "Instance IDs"
  value       = module.compute.instance_ids
}

output "load_balancer_dns" {
  description = "Load balancer DNS name"
  value       = module.compute.load_balancer_dns
}

output "instance_public_ip" {
  description = "First instance public IP"
  value       = length(module.compute.instance_ips) > 0 ? module.compute.instance_ips[0] : ""
}

output "instance_count" {
  description = "Number of deployed instances"
  value       = length(module.compute.instance_ips)
}