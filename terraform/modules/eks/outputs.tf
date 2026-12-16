output "cluster_name" {
  description = "EKS cluster name"
  value       = aws_eks_cluster.main.name
}

output "cluster_endpoint" {
  description = "EKS API server endpoint"
  value       = aws_eks_cluster.main.endpoint
}

output "cluster_certificate_authority_data" {
  description = "EKS cluster certificate authority data"
  value       = aws_eks_cluster.main.certificate_authority[0].data
  sensitive   = true
}

output "cluster_version" {
  description = "EKS Kubernetes version"
  value       = aws_eks_cluster.main.version
}

output "node_group_name" {
  description = "Baseline managed node group name"
  value       = aws_eks_node_group.baseline.node_group_name
}

output "kms_key_arn" {
  description = "KMS key ARN used for Kubernetes Secrets encryption"
  value       = aws_kms_key.eks_secrets.arn
}

output "launch_template_id" {
  description = "Worker node launch template ID"
  value       = aws_launch_template.eks_nodes.id
}