variable "partition" {
  type = string
}

variable "cluster_name" {
  type = string
}

variable "cluster_arn" {
  type = string
}

resource "aws_ecr_repository" "stock_ticker" {
  name                 = "${var.cluster_name}/stock-ticker"
  image_tag_mutability = "IMMUTABLE"
  force_delete         = true # Delete demo images when tearing down the lab.
}

# Create the access key outside Terraform so it never enters Terraform state.
resource "aws_iam_user" "github_actions" {
  name = "${var.cluster_name}-github-actions"
}

resource "aws_iam_user_policy" "github_actions" {
  name = "publish-and-deploy-stock-ticker"
  user = aws_iam_user.github_actions.name
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = "ecr:GetAuthorizationToken"
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:CompleteLayerUpload",
          "ecr:InitiateLayerUpload",
          "ecr:PutImage",
          "ecr:UploadLayerPart",
        ]
        Resource = aws_ecr_repository.stock_ticker.arn
      },
      {
        Effect   = "Allow"
        Action   = "eks:DescribeCluster"
        Resource = var.cluster_arn
      },
    ]
  })
}

resource "aws_eks_access_entry" "github_actions" {
  cluster_name  = var.cluster_name
  principal_arn = aws_iam_user.github_actions.arn
  type          = "STANDARD"
}

resource "aws_eks_access_policy_association" "github_actions" {
  cluster_name  = aws_eks_access_entry.github_actions.cluster_name
  principal_arn = aws_eks_access_entry.github_actions.principal_arn
  policy_arn    = "arn:${var.partition}:eks::aws:cluster-access-policy/AmazonEKSEditPolicy"

  access_scope {
    type       = "namespace"
    namespaces = ["stock-ticker"]
  }
}

output "ecr_repository_url" {
  value = aws_ecr_repository.stock_ticker.repository_url
}
