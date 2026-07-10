terraform {
  required_providers {
    aws = {
      source = "hashicorp/aws"
    }
  }
}

resource "aws_security_group" "app" {
  name        = "stacks-demo-${var.environment}-app"
  description = "App security group for the stacks demo"
  vpc_id      = var.vpc_id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "stacks-demo-${var.environment}-app"
  }
}

resource "aws_s3_bucket" "artifacts" {
  bucket_prefix = "stacks-demo-${var.environment}-"
  force_destroy = true

  tags = {
    Name = "stacks-demo-${var.environment}-artifacts"
  }
}

resource "aws_s3_bucket_public_access_block" "artifacts" {
  bucket = aws_s3_bucket.artifacts.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}
