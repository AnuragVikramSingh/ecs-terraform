output "alb_dns_name" {
  description = "DNS name of the Application Load Balancer"
  value       = module.alb.alb_dns_name
}

output "alb_arn" {
  description = "ARN of the Application Load Balancer"
  value       = module.alb.alb_arn
}

output "ecs_cluster_name" {
  description = "Name of the ECS cluster"
  value       = module.ecs.cluster_name
}

output "ecs_service_name" {
  description = "Name of the ECS service"
  value       = module.ecs.service_name
}

output "vpc_id" {
  description = "ID of the VPC"
  value       = module.networking.vpc_id
}

output "private_subnet_ids" {
  description = "IDs of the private subnets"
  value       = module.networking.private_subnet_ids
}

output "public_subnet_ids" {
  description = "IDs of the public subnets"
  value       = module.networking.public_subnet_ids
}

output "task_definition_arn" {
  description = "ARN of the ECS task definition"
  value       = module.ecs.task_definition_arn
}

output "alb_security_group_id" {
  description = "ID of the ALB security group"
  value       = module.security.alb_security_group_id
}

output "ecs_security_group_id" {
  description = "ID of the ECS tasks security group"
  value       = module.security.ecs_security_group_id
}

output "secret_arn" {
  description = "ARN of the Secrets Manager secret for the ECS service"
  value       = module.ecs.secret_arn
}

output "cpu_high_alarm_arn" {
  description = "ARN of the CPU high utilization CloudWatch alarm"
  value       = module.monitoring.cpu_high_alarm_arn
}

output "memory_high_alarm_arn" {
  description = "ARN of the memory high utilization CloudWatch alarm"
  value       = module.monitoring.memory_high_alarm_arn
}

output "unhealthy_hosts_alarm_arn" {
  description = "ARN of the unhealthy hosts CloudWatch alarm"
  value       = module.monitoring.unhealthy_hosts_alarm_arn
}
