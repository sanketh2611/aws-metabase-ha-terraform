output "application_url" {
  description = "Metabase application URL"
  value       = "http://${module.loadbalancer.dns_name}"
}

output "vpc_id" {
  value = module.network.vpc_id
}

output "database_endpoint" {
  value = module.database.address
}

output "autoscaling_group" {
  value = module.compute.asg_name
}

output "cloudwatch_dashboard" {
  value = module.monitoring.dashboard_name
}

output "application_log_group" {
  value = module.compute.log_group_name
}