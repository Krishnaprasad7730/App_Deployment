output "eks_cluster_role_arn" {
  value = aws_iam_role.eks_cluster.arn
}

output "eks_node_role_arn" {
  value = aws_iam_role.eks_node.arn
}

output "jenkins_role_arn" {
  value = aws_iam_role.jenkins.arn
}

output "jenkins_instance_profile_name" {
  value = aws_iam_instance_profile.jenkins.name
}
output "ebs_csi_driver_role_arn" {
  description = "IAM role ARN for the EBS CSI Driver"
  value       = aws_iam_role.ebs_csi_driver.arn
}
