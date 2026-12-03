terraform_binary = "terraform"

terraform {
  source = "../terraform//."
}

# Keep local state with the lab files, outside Terragrunt's disposable cache.
generate "backend" {
  path      = "backend.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<-EOF
    terraform {
      backend "local" {
        path = ${jsonencode("${dirname(get_terragrunt_dir())}/terraform.tfstate")}
      }
    }
  EOF
}

inputs = {
  region       = "us-east-1"
  cluster_name = "eks-blue-green-lab"

  # Upgrade the control plane without changing the existing blue workers.
  cluster_version = "1.35"

  node_groups = {
    blue = {
      version      = "1.35"
      desired_size = 2
    }

    # Add this group only after the control-plane upgrade succeeds.
    # green = {
    #   version      = "1.36"
    #   desired_size = 2
    # }
  }

  # These builds are compatible with both EKS 1.35 and 1.36 in us-east-1.
  addon_versions = {
    "vpc-cni"    = "v1.22.4-eksbuild.14"
    "coredns"    = "v1.13.2-eksbuild.75"
    "kube-proxy" = "v1.35.3-eksbuild.69"
  }
}
