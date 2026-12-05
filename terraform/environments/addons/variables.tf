variable "aws_region" {
  description = "AWS region where the EKS cluster is deployed"
  type        = string
  default     = "ap-south-2"
}

variable "cluster_name" {
  description = "Existing EKS cluster name"
  type        = string
  default     = "employee-portal-poc-dev-eks"
}
