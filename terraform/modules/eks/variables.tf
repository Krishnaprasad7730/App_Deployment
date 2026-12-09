variable "project_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "cluster_version" {
  type    = string
}

variable "cluster_role_arn" {
  type = string
}

variable "node_role_arn" {
  type = string
}

variable "private_subnet_ids" {
  type = list(string)
}

variable "cluster_security_group_id" {
  type = string
}

variable "node_security_group_id" {
  type = string
}

variable "node_instance_types" {
  type    = list(string)
}

variable "node_desired_size" {
  type    = number
}

variable "node_min_size" {
  type    = number
}

variable "node_max_size" {
  type    = number
}

variable "cluster_endpoint_public_access_cidrs" {
  description = "Public IP CIDRs allowed to access the Kubernetes API"
  type        = list(string)
}
variable "ebs_csi_driver_role_arn" {
  description = "IAM role ARN for the EBS CSI Driver"
  type        = string
}
