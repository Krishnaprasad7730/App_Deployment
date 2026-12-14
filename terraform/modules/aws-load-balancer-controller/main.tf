locals {
  name_prefix = "${var.project_name}-${var.environment}"
}

# Pod Identity trust policy

data "aws_iam_policy_document" "assume_role" {
  statement {
    effect = "Allow"

    actions = [
      "sts:AssumeRole",
      "sts:TagSession"
    ]

    principals {
      type = "Service"

      identifiers = [
        "pods.eks.amazonaws.com"
      ]
    }
  }
}

# Controller IAM policy

resource "aws_iam_policy" "controller" {
  name        = "${local.name_prefix}-aws-load-balancer-controller"
  description = "IAM permissions for AWS Load Balancer Controller"

  policy = file("${path.module}/iam_policy.json")
}

# Controller IAM role

resource "aws_iam_role" "controller" {
  name               = "${local.name_prefix}-aws-load-balancer-controller"
  assume_role_policy = data.aws_iam_policy_document.assume_role.json
}

# Attach permissions

resource "aws_iam_role_policy_attachment" "controller" {
  role       = aws_iam_role.controller.name
  policy_arn = aws_iam_policy.controller.arn
}

# EKS Pod Identity association

resource "aws_eks_pod_identity_association" "controller" {
  cluster_name    = var.cluster_name
  namespace       = "kube-system"
  service_account = "aws-load-balancer-controller"

  role_arn = aws_iam_role.controller.arn

  depends_on = [
    aws_iam_role_policy_attachment.controller
  ]

  tags = {
    Name        = "${local.name_prefix}-lbc-pod-identity"
    Environment = var.environment
  }
}
