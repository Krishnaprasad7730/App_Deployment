output "controller_role_arn" {
  value = aws_iam_role.controller.arn
}

output "controller_policy_arn" {
  value = aws_iam_policy.controller.arn
}

output "pod_identity_association_id" {
  value = aws_eks_pod_identity_association.controller.association_id
}
