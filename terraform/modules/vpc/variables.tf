variable "project_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "vpc_cidr" {
  type    = string
  default = "10.0.0.0/16"
}

variable "cluster_name" {
  type = string
}

variable "az_count" {
  type    = number
  default = 2
}

variable "single_nat_gateway" {
  description = "Use one NAT Gateway instead of one per AZ"
  type        = bool
  default     = false
}

variable "availability_zone_names" {
  description = "Explicitly approved Availability Zones"
  type        = list(string)

  default = [
    "ap-south-2a",
    "ap-south-2b",
    "ap-south-2c"
  ]
}
