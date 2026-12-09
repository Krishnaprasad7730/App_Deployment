variable "project_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "vpc_cidr" {
  type    = string
}

variable "cluster_name" {
  type = string
}

variable "az_count" {
  type    = number
}

variable "single_nat_gateway" {
  description = "Use one NAT Gateway instead of one per AZ"
  type        = bool
}

variable "availability_zone_names" {
  description = "Explicitly approved Availability Zones"
  type        = list(string)
}
