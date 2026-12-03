locals {
  aws_policy_prefix = "arn:${var.partition}:iam::aws:policy"
}

resource "aws_iam_role" "cluster" {
  name = "${var.cluster_name}-cluster"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "eks.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "cluster" {
  role       = aws_iam_role.cluster.name
  policy_arn = "${local.aws_policy_prefix}/AmazonEKSClusterPolicy"
}

resource "aws_iam_role" "workers" {
  name = "${var.cluster_name}-workers"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "workers" {
  for_each = toset([
    "AmazonEKSWorkerNodePolicy",
    "AmazonEC2ContainerRegistryPullOnly",
    # For this lab, the VPC CNI uses the worker role.
    "AmazonEKS_CNI_Policy",
  ])

  role       = aws_iam_role.workers.name
  policy_arn = "${local.aws_policy_prefix}/${each.key}"
}

resource "aws_eks_cluster" "lab" {
  name     = var.cluster_name
  role_arn = aws_iam_role.cluster.arn
  version  = var.cluster_version

  access_config {
    authentication_mode                         = "API"
    bootstrap_cluster_creator_admin_permissions = true
  }

  upgrade_policy {
    support_type = "STANDARD"
  }

  vpc_config {
    subnet_ids              = var.subnet_ids
    endpoint_private_access = true
    endpoint_public_access  = true
    public_access_cidrs     = ["0.0.0.0/0"] # Allow GitHub-hosted CD runners to reach the authenticated API.
  }

  depends_on = [aws_iam_role_policy_attachment.cluster]
}

resource "aws_eks_node_group" "workers" {
  for_each = var.node_groups

  cluster_name    = aws_eks_cluster.lab.name
  node_group_name = each.key
  node_role_arn   = aws_iam_role.workers.arn
  subnet_ids      = var.subnet_ids

  version        = each.value.version
  ami_type       = "AL2023_x86_64_STANDARD"
  instance_types = ["t3.medium"]
  capacity_type  = "ON_DEMAND"
  disk_size      = 20

  scaling_config {
    desired_size = each.value.desired_size
    min_size     = each.value.desired_size
    max_size     = each.value.desired_size
  }

  labels = { pool = each.key }

  depends_on = [aws_iam_role_policy_attachment.workers]
}

resource "aws_eks_addon" "lab" {
  for_each = var.addon_versions

  cluster_name  = aws_eks_cluster.lab.name
  addon_name    = each.key
  addon_version = each.value

  # Adopt the components EKS bootstraps, with no custom settings to migrate.
  resolve_conflicts_on_create = "OVERWRITE"
  resolve_conflicts_on_update = "PRESERVE"

  # CoreDNS needs somewhere to schedule before the managed add-on can be ready.
  depends_on = [aws_eks_node_group.workers]
}

output "cluster_name" {
  value = aws_eks_cluster.lab.name
}

output "cluster_arn" {
  value = aws_eks_cluster.lab.arn
}
