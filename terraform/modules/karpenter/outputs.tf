output "karpenter_controller_role_arn" {
  description = "Karpenter controller IAM role ARN"
  value       = aws_iam_role.karpenter_controller.arn
}

output "karpenter_node_role_arn" {
  description = "Karpenter EC2 node IAM role ARN"
  value       = aws_iam_role.karpenter_node.arn
}

output "karpenter_node_role_name" {
  description = "Karpenter EC2 node IAM role name"
  value       = aws_iam_role.karpenter_node.name
}

output "karpenter_instance_profile_name" {
  description = "Karpenter EC2 node instance profile name"
  value       = aws_iam_instance_profile.karpenter_node.name
}

output "karpenter_instance_profile_arn" {
  description = "Karpenter EC2 node instance profile ARN"
  value       = aws_iam_instance_profile.karpenter_node.arn
}

output "karpenter_interruption_queue_name" {
  description = "Karpenter interruption SQS queue name"
  value       = aws_sqs_queue.karpenter_interruption.name
}

output "karpenter_interruption_queue_arn" {
  description = "Karpenter interruption SQS queue ARN"
  value       = aws_sqs_queue.karpenter_interruption.arn
}

output "karpenter_pod_identity_association_id" {
  description = "Karpenter EKS Pod Identity association ID"
  value       = aws_eks_pod_identity_association.karpenter.association_id
}