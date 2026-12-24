locals {
  name   = "metabase-prod"
  region = "us-east-1"
}

data "aws_availability_zones" "available" {
  state = "available"
}

module "network" {
  source = "../../modules/network"

  name               = local.name
  vpc_cidr           = "10.1.0.0/16"
  azs                = slice(data.aws_availability_zones.available.names, 0, 2)
  single_nat_gateway = false
}

module "security" {
  source = "../../modules/security"

  name         = local.name
  vpc_id       = module.network.vpc_id
  allowed_cidr = var.allowed_cidr
}

module "database" {
  source = "../../modules/database"

  name              = local.name
  subnet_ids        = module.network.database_subnet_ids
  security_group_id = module.security.database_sg_id

  instance_class = "db.t4g.micro"
  multi_az       = true
  disposable_lab = true
}

module "iam" {
  source = "../../modules/iam"

  name          = local.name
  region        = local.region
  db_secret_arn = module.database.secret_arn
}

module "loadbalancer" {
  source = "../../modules/loadbalancer"

  name              = local.name
  vpc_id            = module.network.vpc_id
  subnet_ids        = module.network.public_subnet_ids
  security_group_id = module.security.alb_sg_id
}

module "compute" {
  source = "../../modules/compute"

  name                  = local.name
  region                = local.region
  subnet_ids            = module.network.app_subnet_ids
  security_group_id     = module.security.app_sg_id
  instance_profile_name = module.iam.instance_profile_name
  target_group_arn      = module.loadbalancer.target_group_arn

  db_address     = module.database.address
  db_port        = module.database.port
  db_name        = module.database.db_name
  db_secret_arn  = module.database.secret_arn
  app_secret_arn = module.iam.app_secret_arn

  instance_type    = "t3.medium"
  min_size         = 2
  max_size         = 4
  desired_capacity = 2

  depends_on = [
    module.network,
    module.loadbalancer,
    module.security
  ]
}

module "monitoring" {
  source = "../../modules/monitoring"

  name                    = local.name
  region                  = local.region
  alb_arn_suffix          = module.loadbalancer.alb_arn_suffix
  target_group_arn_suffix = module.loadbalancer.target_group_arn_suffix
  minimum_healthy_hosts   = 2

  db_identifier = module.database.identifier
  asg_name      = module.compute.asg_name
  email         = var.alert_email
}