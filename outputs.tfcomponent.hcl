output "vpc_id" {
  description = "VPC ID for this deployment"
  type        = string
  value       = component.network.vpc_id
}

output "bucket_name" {
  description = "Artifacts bucket name for this deployment"
  type        = string
  value       = component.app.bucket_name
}
