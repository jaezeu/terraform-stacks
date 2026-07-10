component "network" {
  source = "./modules/network"

  inputs = {
    environment = var.environment
    vpc_cidr    = var.vpc_cidr
  }

  providers = {
    aws = provider.aws.this
  }
}

component "app" {
  source = "./modules/app"

  inputs = {
    environment = var.environment
    vpc_id      = component.network.vpc_id
    subnet_id   = component.network.subnet_id
  }

  providers = {
    aws = provider.aws.this
  }
}
