variable "aws_region" {
  description = "AWS region where the EKS cluster is deployed"
  type        = string
}

variable "cluster_name" {
  description = "Existing EKS cluster name"
  type        = string
}
