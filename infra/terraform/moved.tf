# Preserve resources in local state from the original flat layout.
moved {
  from = aws_vpc.lab
  to   = module.network.aws_vpc.lab
}

moved {
  from = aws_internet_gateway.lab
  to   = module.network.aws_internet_gateway.lab
}

moved {
  from = aws_subnet.public
  to   = module.network.aws_subnet.public
}

moved {
  from = aws_route_table.public
  to   = module.network.aws_route_table.public
}

moved {
  from = aws_route.internet
  to   = module.network.aws_route.internet
}

moved {
  from = aws_route_table_association.public
  to   = module.network.aws_route_table_association.public
}

moved {
  from = aws_iam_role.cluster
  to   = module.eks.aws_iam_role.cluster
}

moved {
  from = aws_iam_role_policy_attachment.cluster
  to   = module.eks.aws_iam_role_policy_attachment.cluster
}

moved {
  from = aws_iam_role.workers
  to   = module.eks.aws_iam_role.workers
}

moved {
  from = aws_iam_role_policy_attachment.workers
  to   = module.eks.aws_iam_role_policy_attachment.workers
}

moved {
  from = aws_eks_cluster.lab
  to   = module.eks.aws_eks_cluster.lab
}

moved {
  from = aws_eks_node_group.workers
  to   = module.eks.aws_eks_node_group.workers
}

moved {
  from = aws_eks_addon.lab
  to   = module.eks.aws_eks_addon.lab
}

moved {
  from = aws_ecr_repository.stock_ticker
  to   = module.delivery.aws_ecr_repository.stock_ticker
}

moved {
  from = aws_iam_user.github_actions
  to   = module.delivery.aws_iam_user.github_actions
}

moved {
  from = aws_iam_user_policy.github_actions
  to   = module.delivery.aws_iam_user_policy.github_actions
}

moved {
  from = aws_eks_access_entry.github_actions
  to   = module.delivery.aws_eks_access_entry.github_actions
}

moved {
  from = aws_eks_access_policy_association.github_actions
  to   = module.delivery.aws_eks_access_policy_association.github_actions
}
