output "bucket_name" {
  description = "Name of the artifacts bucket"
  value       = aws_s3_bucket.artifacts.bucket
}

output "security_group_id" {
  description = "ID of the app security group"
  value       = aws_security_group.app.id
}
