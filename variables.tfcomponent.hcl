variable "environment" {
  description = "Environment name for this deployment (e.g. dev, prod)"
  type        = string
}

variable "aws_region" {
  description = "AWS region for this deployment"
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "role_arn" {
  description = "ARN of the IAM role HCP Terraform assumes via OIDC"
  type        = string
}

variable "identity_token" {
  description = "OIDC token issued by HCP Terraform for this deployment"
  type        = string
  ephemeral   = true
}
