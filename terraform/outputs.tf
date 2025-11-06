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