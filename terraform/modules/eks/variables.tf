# --------------------------------------------------
# Project Configuration
# --------------------------------------------------

variable "project_name" {
  description = "Project name used for resource naming"
  type        = string
}

variable "environment" {
  description = "Deployment environment"
  type        = string
}

variable "tags" {
  description = "Common resource tags"
  type        = map(string)
  default     = {}
}

# --------------------------------------------------
# EKS Cluster Configuration
# --------------------------------------------------

variable "cluster_version" {
  description = "Kubernetes version for EKS"
  type        = string
}

variable "cluster_role_arn" {
  description = "IAM role ARN used by the EKS control plane"
  type        = string
}

variable "eks_authentication_mode" {
  description = "EKS authentication mode"
  type        = string

  validation {
    condition = contains(
      ["API", "API_AND_CONFIG_MAP", "CONFIG_MAP"],
      var.eks_authentication_mode
    )
    error_message = "Invalid EKS authentication mode."
  }
}

variable "eks_bootstrap_cluster_creator_admin_permissions" {
  description = "Grant cluster creator administrator permissions"
  type        = bool
}

variable "cluster_encryption_resources" {
  description = "Kubernetes resources encrypted using the KMS key"
  type        = list(string)
  default     = ["secrets"]
}

variable "cluster_endpoint_private_access" {
  description = "Enable private EKS API endpoint access"
  type        = bool
}

variable "cluster_endpoint_public_access" {
  description = "Enable public EKS API endpoint access"
  type        = bool
}

variable "cluster_endpoint_public_access_cidrs" {
  description = "CIDRs permitted to access the public Kubernetes API endpoint"
  type        = list(string)
}

variable "cluster_log_types" {
  description = "EKS control plane log types"
  type        = list(string)
}

# --------------------------------------------------
# Networking
# --------------------------------------------------

variable "private_subnet_ids" {
  description = "Private subnet IDs for EKS"
  type        = list(string)
}

variable "cluster_security_group_id" {
  description = "EKS cluster security group ID"
  type        = string
}

variable "node_security_group_id" {
  description = "Worker node security group ID"
  type        = string
}

# --------------------------------------------------
# Worker Node Configuration
# --------------------------------------------------

variable "node_role_arn" {
  description = "IAM role ARN for worker nodes"
  type        = string
}

variable "node_instance_types" {
  description = "EC2 instance types for baseline nodes"
  type        = list(string)
}

variable "node_capacity_type" {
  description = "Worker node capacity type"
  type        = string

  validation {
    condition     = contains(["ON_DEMAND", "SPOT"], var.node_capacity_type)
    error_message = "Capacity type must be ON_DEMAND or SPOT."
  }
}

variable "node_ami_type" {
  description = "AMI type for EKS worker nodes"
  type        = string
}

variable "node_desired_size" {
  description = "Desired number of baseline nodes"
  type        = number
}

variable "node_min_size" {
  description = "Minimum number of baseline nodes"
  type        = number
}

variable "node_max_size" {
  description = "Maximum number of baseline nodes"
  type        = number
}

variable "node_max_unavailable" {
  description = "Maximum unavailable nodes during updates"
  type        = number
}

# --------------------------------------------------
# Worker Node Storage
# --------------------------------------------------

variable "node_device_name" {
  description = "Root block device name"
  type        = string
}

variable "node_volume_size" {
  description = "Worker node root volume size in GB"
  type        = number
}

variable "node_volume_type" {
  description = "Worker node EBS volume type"
  type        = string
}

variable "node_volume_encrypted" {
  description = "Enable EBS encryption"
  type        = bool
}

variable "node_volume_delete_on_termination" {
  description = "Delete EBS volume when worker instance terminates"
  type        = bool
}

# --------------------------------------------------
# Instance Metadata Configuration
# --------------------------------------------------

variable "node_metadata_http_endpoint" {
  description = "Enable or disable EC2 metadata endpoint"
  type        = string
}

variable "node_metadata_http_tokens" {
  description = "IMDS token requirement"
  type        = string

  validation {
    condition     = contains(["optional", "required"], var.node_metadata_http_tokens)
    error_message = "IMDS tokens must be optional or required."
  }
}

variable "node_metadata_hop_limit" {
  description = "IMDS response hop limit"
  type        = number
}

# --------------------------------------------------
# KMS Configuration
# --------------------------------------------------

variable "kms_enable_key_rotation" {
  description = "Enable automatic KMS key rotation"
  type        = bool
}

variable "kms_deletion_window" {
  description = "KMS key deletion waiting period"
  type        = number
}

# --------------------------------------------------
# EKS Add-on Configuration
# --------------------------------------------------

variable "addon_conflict_resolution" {
  description = "Conflict resolution strategy for EKS add-ons"
  type        = string

  validation {
    condition = contains(
      ["NONE", "OVERWRITE"],
      var.addon_conflict_resolution
    )
    error_message = "Add-on conflict resolution must be NONE or OVERWRITE."
  }
}

variable "addon_versions" {
  description = "Optional pinned versions for EKS add-ons"
  type        = map(string)
  default     = {}
}

# --------------------------------------------------
# EBS CSI Driver
# --------------------------------------------------

variable "ebs_csi_driver_role_arn" {
  description = "IAM role ARN for EBS CSI Driver Pod Identity"
  type        = string
}

variable "ebs_csi_service_account" {
  description = "Kubernetes service account used by EBS CSI Driver"
  type        = string
}