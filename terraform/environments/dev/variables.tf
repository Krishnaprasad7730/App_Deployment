variable "aws_region" {
  description = "AWS region for infrastructure deployment"
  type        = string
  default     = "ap-south-2"
}

variable "project_name" {
  description = "Name of the DevOps project"
  type        = string
  default     = "employee-portal-poc"
}

variable "environment" {
  description = "Deployment environment"
  type        = string
  default     = "dev"
}
variable "cluster_endpoint_public_access_cidrs" {
  description = "Your public IP CIDR allowed to access the EKS API"
  type        = list(string)
}
