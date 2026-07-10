variable "environment" {
  description = "Environment name (e.g. dev, prod)"
  type        = string
}

variable "vpc_id" {
  description = "VPC to place the app security group in (from the network component)"
  type        = string
}

variable "subnet_id" {
  description = "Subnet the app would run in (from the network component)"
  type        = string
}
