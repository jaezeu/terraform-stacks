identity_token "aws" {
  audience = ["aws.workload.identity"]
}

locals {
  # Value of `terraform output role_arn` from ./bootstrap
  role_arn = "arn:aws:iam::ACCOUNT_ID:role/tf-stacks-demo"
}

deployment "dev" {
  inputs = {
    environment    = "dev"
    aws_region     = "ap-southeast-1"
    vpc_cidr       = "10.10.0.0/16"
    role_arn       = local.role_arn
    identity_token = identity_token.aws.jwt
  }
}

deployment "prod" {
  inputs = {
    environment    = "prod"
    aws_region     = "us-east-1"
    vpc_cidr       = "10.20.0.0/16"
    role_arn       = local.role_arn
    identity_token = identity_token.aws.jwt
  }
}

deployment_auto_approve "no_changes" {
  check {
    condition = context.plan.changes.total == 0
    reason    = "Plan has changes."
  }
}

deployment_auto_approve "dev_only" {
  check {
    condition = context.plan.deployment == deployment.dev
    reason    = "Plan is not for the dev deployment."
  }
}
