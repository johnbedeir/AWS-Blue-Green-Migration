variable "partition" {
  type = string
}

variable "subnet_ids" {
  type = list(string)
}

variable "cluster_name" {
  type = string
}

variable "cluster_version" {
  type = string
}

variable "node_groups" {
  type = map(object({
    version      = string
    desired_size = number
  }))
}

variable "addon_versions" {
  type = object({
    vpc-cni    = string
    coredns    = string
    kube-proxy = string
  })
}
