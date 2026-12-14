output "project_name" {
  value = var.project_name
}

output "aws_region" {
  value = var.aws_region
}

output "environment" {
  value = var.environment
}

output "vpc_id" {
  description = "VPC ID"
  value       = module.vpc.vpc_id
}

output "public_subnet_ids" {
  description = "Public subnet IDs"
  value       = module.vpc.public_subnet_ids
}

output "private_subnet_ids" {
  description = "Private subnet IDs"
  value       = module.vpc.private_subnet_ids
}

output "availability_zones" {
  description = "Availability zones"
  value       = module.vpc.availability_zones
}
output "eks_cluster_role_arn" {
  value = module.iam.eks_cluster_role_arn
}

output "eks_node_role_arn" {
  value = module.iam.eks_node_role_arn
}

output "jenkins_instance_profile_name" {
  value = module.iam.jenkins_instance_profile_name
}
output "eks_cluster_security_group_id" {
  value = module.security_groups.eks_cluster_security_group_id
}

output "eks_node_security_group_id" {
  value = module.security_groups.eks_node_security_group_id
}

output "ecr_repository_name" {
  description = "ECR repository name"
  value       = module.ecr.repository_name
}

output "ecr_repository_url" {
  description = "ECR repository URL"
  value       = module.ecr.repository_url
}
output "eks_cluster_name" {
  value = module.eks.cluster_name
}

output "eks_cluster_endpoint" {
  value = module.eks.cluster_endpoint
}

output "eks_cluster_version" {
  value = module.eks.cluster_version
}

output "eks_node_group_name" {
  value = module.eks.node_group_name
}
output "karpenter_controller_role_arn" {
  value = module.karpenter.karpenter_controller_role_arn
}

output "karpenter_node_role_arn" {
  value = module.karpenter.karpenter_node_role_arn
}

output "karpenter_instance_profile_name" {
  value = module.karpenter.karpenter_instance_profile_name
}

output "karpenter_interruption_queue_name" {
  value = module.karpenter.karpenter_interruption_queue_name
}
output "aws_load_balancer_controller_role_arn" {
  value = module.aws_load_balancer_controller.controller_role_arn
}

output "aws_load_balancer_controller_policy_arn" {
  value = module.aws_load_balancer_controller.controller_policy_arn
}

output "aws_load_balancer_controller_pod_identity_id" {
  value = module.aws_load_balancer_controller.pod_identity_association_id
}
