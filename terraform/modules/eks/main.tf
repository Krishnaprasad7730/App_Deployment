locals {
  cluster_name = "${var.project_name}-${var.environment}-eks"

  common_tags = merge(
    var.tags,
    {
      Project     = var.project_name
      Environment = var.environment
      ManagedBy   = "Terraform"
    }
  )
}

data "aws_caller_identity" "current" {}

data "aws_iam_policy_document" "eks_secrets" {
  statement {
    sid    = "EnableAccountRootPermissions"
    effect = "Allow"

    actions   = ["kms:*"]
    resources = ["*"]

    principals {
      type = "AWS"

      identifiers = [
        "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"
      ]
    }
  }
}

# --------------------------------------------------
# Worker Node Launch Template
# --------------------------------------------------

resource "aws_launch_template" "eks_nodes" {
  name_prefix = "${local.cluster_name}-nodes-"

  vpc_security_group_ids = [
    var.cluster_security_group_id,
    var.node_security_group_id
  ]

  block_device_mappings {
    device_name = var.node_device_name

    ebs {
      volume_size           = var.node_volume_size
      volume_type           = var.node_volume_type
      encrypted             = var.node_volume_encrypted
      delete_on_termination = var.node_volume_delete_on_termination
    }
  }

  metadata_options {
    http_endpoint               = var.node_metadata_http_endpoint
    http_tokens                 = var.node_metadata_http_tokens
    http_put_response_hop_limit = var.node_metadata_hop_limit
  }
  user_data = base64encode(<<-EOF
MIME-Version: 1.0
Content-Type: multipart/mixed; boundary="BOUNDARY"

--BOUNDARY
Content-Type: application/node.eks.aws

apiVersion: node.eks.aws/v1alpha1
kind: NodeConfig
spec:
  cluster:
    name: ${aws_eks_cluster.main.name}
    apiServerEndpoint: ${aws_eks_cluster.main.endpoint}
    certificateAuthority: ${aws_eks_cluster.main.certificate_authority[0].data}
    cidr: ${aws_eks_cluster.main.kubernetes_network_config[0].service_ipv4_cidr}

--BOUNDARY
Content-Type: text/x-shellscript; charset="us-ascii"

#!/bin/bash
set -euo pipefail

echo "vm.max_map_count=262144" > /etc/sysctl.d/99-elasticsearch.conf
sysctl --system

--BOUNDARY--
EOF
  )
  tag_specifications {
    resource_type = "instance"
    tags          = local.common_tags
  }

  tags = local.common_tags
}

# --------------------------------------------------
# KMS Key for EKS Kubernetes Secrets
# --------------------------------------------------

resource "aws_kms_key" "eks_secrets" {
  description             = "${local.cluster_name} Kubernetes secrets encryption"
  enable_key_rotation     = var.kms_enable_key_rotation
  deletion_window_in_days = var.kms_deletion_window

  policy = data.aws_iam_policy_document.eks_secrets.json

  tags = merge(
    local.common_tags,
    {
      Name = "${local.cluster_name}-secrets"
    }
  )
}

# --------------------------------------------------
# EKS Cluster
# --------------------------------------------------

resource "aws_eks_cluster" "main" {
  name     = local.cluster_name
  role_arn = var.cluster_role_arn
  version  = var.cluster_version

  encryption_config {
    provider {
      key_arn = aws_kms_key.eks_secrets.arn
    }

    resources = var.cluster_encryption_resources
  }

  access_config {
    authentication_mode = var.eks_authentication_mode

    bootstrap_cluster_creator_admin_permissions = (
      var.eks_bootstrap_cluster_creator_admin_permissions
    )
  }

  vpc_config {
    subnet_ids              = var.private_subnet_ids
    security_group_ids      = [var.cluster_security_group_id]
    endpoint_private_access = var.cluster_endpoint_private_access
    endpoint_public_access  = var.cluster_endpoint_public_access
    public_access_cidrs     = var.cluster_endpoint_public_access_cidrs
  }

  enabled_cluster_log_types = var.cluster_log_types

  tags = merge(
    local.common_tags,
    {
      Name = local.cluster_name
    }
  )

  depends_on = [
    aws_kms_key.eks_secrets
  ]
}

# --------------------------------------------------
# EKS Add-ons
# --------------------------------------------------

resource "aws_eks_addon" "vpc_cni" {
  cluster_name = aws_eks_cluster.main.name
  addon_name   = "vpc-cni"

  addon_version = lookup(var.addon_versions, "vpc-cni", null)

  resolve_conflicts_on_create = var.addon_conflict_resolution
  resolve_conflicts_on_update = var.addon_conflict_resolution
}

resource "aws_eks_addon" "kube_proxy" {
  cluster_name = aws_eks_cluster.main.name
  addon_name   = "kube-proxy"

  addon_version = lookup(var.addon_versions, "kube-proxy", null)

  resolve_conflicts_on_create = var.addon_conflict_resolution
  resolve_conflicts_on_update = var.addon_conflict_resolution
}

# --------------------------------------------------
# Baseline Managed Node Group
# --------------------------------------------------

resource "aws_eks_node_group" "baseline" {
  cluster_name    = aws_eks_cluster.main.name
  node_group_name = "${local.cluster_name}-baseline"
  node_role_arn   = var.node_role_arn
  subnet_ids      = var.private_subnet_ids

  instance_types = var.node_instance_types
  capacity_type  = var.node_capacity_type
  ami_type       = var.node_ami_type

  scaling_config {
    desired_size = var.node_desired_size
    min_size     = var.node_min_size
    max_size     = var.node_max_size
  }

  launch_template {
    id      = aws_launch_template.eks_nodes.id
    version = aws_launch_template.eks_nodes.latest_version
  }

  update_config {
    max_unavailable = var.node_max_unavailable
  }

  tags = merge(
    local.common_tags,
    {
      Name = "${local.cluster_name}-baseline"
    }
  )

  depends_on = [
    aws_eks_cluster.main,
    aws_eks_addon.vpc_cni,
    aws_eks_addon.kube_proxy
  ]

  lifecycle {
    ignore_changes = [
      scaling_config[0].desired_size
    ]
  }
}

# --------------------------------------------------
# CoreDNS Add-on
# --------------------------------------------------

resource "aws_eks_addon" "coredns" {
  cluster_name = aws_eks_cluster.main.name
  addon_name   = "coredns"

  addon_version = lookup(var.addon_versions, "coredns", null)

  resolve_conflicts_on_create = var.addon_conflict_resolution
  resolve_conflicts_on_update = var.addon_conflict_resolution

  depends_on = [
    aws_eks_node_group.baseline
  ]
}

# --------------------------------------------------
# EKS Pod Identity Agent
# --------------------------------------------------

resource "aws_eks_addon" "pod_identity_agent" {
  cluster_name = aws_eks_cluster.main.name
  addon_name   = "eks-pod-identity-agent"

  addon_version = lookup(var.addon_versions, "eks-pod-identity-agent", null)

  resolve_conflicts_on_create = var.addon_conflict_resolution
  resolve_conflicts_on_update = var.addon_conflict_resolution

  depends_on = [
    aws_eks_node_group.baseline
  ]
}

# --------------------------------------------------
# Metrics Server Add-on
# --------------------------------------------------

resource "aws_eks_addon" "metrics_server" {
  cluster_name = aws_eks_cluster.main.name
  addon_name   = "metrics-server"

  addon_version = lookup(var.addon_versions, "metrics-server", null)

  resolve_conflicts_on_create = var.addon_conflict_resolution
  resolve_conflicts_on_update = var.addon_conflict_resolution

  depends_on = [
    aws_eks_node_group.baseline
  ]
}

# --------------------------------------------------
# EBS CSI Driver Add-on
# --------------------------------------------------

resource "aws_eks_addon" "ebs_csi_driver" {
  cluster_name = aws_eks_cluster.main.name
  addon_name   = "aws-ebs-csi-driver"

  addon_version = lookup(var.addon_versions, "aws-ebs-csi-driver", null)

  pod_identity_association {
    service_account = var.ebs_csi_service_account
    role_arn        = var.ebs_csi_driver_role_arn
  }

  resolve_conflicts_on_create = var.addon_conflict_resolution
  resolve_conflicts_on_update = var.addon_conflict_resolution

  depends_on = [
    aws_eks_node_group.baseline,
    aws_eks_addon.pod_identity_agent
  ]
}