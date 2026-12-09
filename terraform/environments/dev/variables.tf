variable "aws_region" {
  description = "AWS region for infrastructure deployment"
  type        = string
}

variable "project_name" {
  description = "Name of the DevOps project"
  type        = string
}

variable "environment" {
  description = "Deployment environment"
  type        = string
}

variable "cluster_endpoint_public_access_cidrs" {
  description = "Public IP CIDRs allowed to access the EKS API"
  type        = list(string)
}

variable "vpc_cidr" {
  description = "CIDR range for the VPC"
  type        = string
}

variable "az_count" {
  description = "Number of Availability Zones to use"
  type        = number
}

variable "availability_zone_names" {
  description = "Availability Zones to use in the VPC"
  type        = list(string)
}

variable "single_nat_gateway" {
  description = "Whether to use a single NAT Gateway"
  type        = bool
}

variable "jenkins_instance_type" {
  description = "EC2 instance type for Jenkins"
  type        = string
}

variable "jenkins_root_volume_size" {
  description = "Jenkins EC2 root volume size in GB"
  type        = number
}

variable "cluster_version" {
  description = "Kubernetes version for EKS"
  type        = string
}

variable "node_instance_types" {
  description = "EC2 instance types for EKS worker nodes"
  type        = list(string)
}

variable "node_desired_size" {
  description = "Desired number of EKS worker nodes"
  type        = number
}

variable "node_min_size" {
  description = "Minimum number of EKS worker nodes"
  type        = number
}

variable "node_max_size" {
  description = "Maximum number of EKS worker nodes"
  type        = number
}
