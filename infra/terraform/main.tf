terraform {
  required_version = ">= 1.7"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = var.region

  default_tags {
    tags = { Project = var.cluster_name }
  }
}

data "aws_partition" "current" {}

module "network" {
  source = "./modules/network"

  cluster_name = var.cluster_name
}

module "eks" {
  source = "./modules/eks"

  partition       = data.aws_partition.current.partition
  subnet_ids      = module.network.subnet_ids
  cluster_name    = var.cluster_name
  cluster_version = var.cluster_version
  node_groups     = var.node_groups
  addon_versions  = var.addon_versions
}

module "delivery" {
  source = "./modules/delivery"

  partition    = data.aws_partition.current.partition
  cluster_name = module.eks.cluster_name
  cluster_arn  = module.eks.cluster_arn
}

output "ecr_repository_url" {
  value = module.delivery.ecr_repository_url
}
