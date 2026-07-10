terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

variable "aws_region" {
  description = "Region to create the IAM resources in (IAM is global; this only affects the API endpoint)"
  type        = string
  default     = "ap-southeast-1"
}

variable "tfc_hostname" {
  description = "HCP Terraform hostname"
  type        = string
  default     = "app.terraform.io"
}

variable "tfc_organization" {
  description = "HCP Terraform organization name"
  type        = string
  default     = "jaz-hashi"
}

variable "tfc_project" {
  description = "HCP Terraform project containing the stack"
  type        = string
  default     = "TF-Stacks"
}

variable "tfc_stack" {
  description = "Name of the stack allowed to assume the role"
  type        = string
  default     = "tf-stack-poc"
}

variable "tfc_audience" {
  description = "OIDC audience claim expected on workload identity tokens"
  type        = string
  default     = "aws.workload.identity"
}

data "tls_certificate" "tfc" {
  url = "https://${var.tfc_hostname}"
}

resource "aws_iam_openid_connect_provider" "tfc" {
  url             = "https://${var.tfc_hostname}"
  client_id_list  = [var.tfc_audience]
  thumbprint_list = [data.tls_certificate.tfc.certificates[0].sha1_fingerprint]
}

data "aws_iam_policy_document" "trust" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.tfc.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "${var.tfc_hostname}:aud"
      values   = [var.tfc_audience]
    }

    # Only runs belonging to this one stack can assume the role
    condition {
      test     = "StringLike"
      variable = "${var.tfc_hostname}:sub"
      values   = ["organization:${var.tfc_organization}:project:${var.tfc_project}:stack:${var.tfc_stack}:*"]
    }
  }
}

resource "aws_iam_role" "stacks" {
  name               = "tf-stacks-demo"
  assume_role_policy = data.aws_iam_policy_document.trust.json
}

resource "aws_iam_role_policy_attachment" "stacks" {
  role       = aws_iam_role.stacks.name
  policy_arn = "arn:aws:iam::aws:policy/PowerUserAccess"
}

output "role_arn" {
  description = "IAM role ARN to set as locals.role_arn in ../deployments.tfdeploy.hcl"
  value       = aws_iam_role.stacks.arn
}
