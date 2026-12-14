# General configuration
aws_region   = "ap-south-2"
project_name = "employee-portal-poc"
environment  = "dev"

# EKS API access
# Replace with your currently verified public IP CIDR before deployment.
cluster_endpoint_public_access_cidrs = ["202.173.126.135/32"]

# VPC configuration
vpc_cidr                = "10.0.0.0/16"
az_count                = 2
availability_zone_names = ["ap-south-2a", "ap-south-2b"]
single_nat_gateway      = false

# Jenkins EC2 configuration
jenkins_instance_type    = "t3.medium"
jenkins_root_volume_size = 50

# EKS configuration
cluster_version     = "1.37"
node_instance_types = ["t3.medium"]
node_desired_size   = 3
node_min_size       = 3
node_max_size       = 3
