terraform {
	required_version = ">= 1.1.0"
	required_providers {
		aws = {
			source  = "hashicorp/aws"
			version = "~> 5.0"
		}
		random = {
			source  = "hashicorp/random"
			version = "~> 3.0"
		}
	}
}

provider "aws" {
	region = var.aws_region
}

module "vpc" {
	source  = "terraform-aws-modules/vpc/aws"
	version = "~> 4.0"

	name = "${var.project_name}-vpc"
	cidr = var.vpc_cidr

	azs             = slice(data.aws_availability_zones.available.names, 0, 2)
	public_subnets  = var.public_subnets
	private_subnets = var.private_subnets

	enable_nat_gateway = true
	single_nat_gateway = true
}

resource "random_id" "bucket" {
	byte_length = 4
}

resource "aws_s3_bucket" "static" {
	bucket = "${var.project_name}-static-${random_id.bucket.hex}"
	acl    = "private"

	server_side_encryption_configuration {
		rule {
			apply_server_side_encryption_by_default {
				sse_algorithm = "AES256"
			}
		}
	}

	lifecycle_rule {
		id      = "expire-temp"
		enabled = true
		expiration {
			days = 365
		}
	}
}

resource "aws_ecr_repository" "app" {
	name = "${var.project_name}-app"
	image_scanning_configuration {
		scan_on_push = true
	}
}

resource "random_password" "db_password" {
	length  = 16
	special = true
}

resource "aws_secretsmanager_secret" "db" {
	name = "${var.project_name}-db-credentials"
}

resource "aws_secretsmanager_secret_version" "db_value" {
	secret_id     = aws_secretsmanager_secret.db.id
	secret_string = jsonencode({
		username = var.db_username
		password = random_password.db_password.result
	})
}

resource "aws_db_subnet_group" "default" {
	name       = "${var.project_name}-db-subnet-group"
	subnet_ids = module.vpc.private_subnets
}

resource "aws_db_instance" "postgres" {
	identifier              = "${var.project_name}-db"
	engine                  = "postgres"
	engine_version          = var.db_engine_version
	instance_class          = var.db_instance_class
	allocated_storage       = var.db_allocated_storage
	name                    = var.db_name
	username                = var.db_username
	password                = random_password.db_password.result
	db_subnet_group_name    = aws_db_subnet_group.default.name
	vpc_security_group_ids  = [module.vpc.default_security_group_id]
	skip_final_snapshot     = true
	publicly_accessible     = false
	backup_retention_period = 7
}

resource "aws_ecs_cluster" "cluster" {
	name = "${var.project_name}-cluster"
}

data "aws_availability_zones" "available" {}

