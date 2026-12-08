locals {
  name_prefix = "${var.project_name}-${var.environment}"
}

# EKS Cluster Security Group
resource "aws_security_group" "eks_cluster" {
  name        = "${local.name_prefix}-eks-cluster-sg"
  description = "Security group for EKS cluster"
  vpc_id      = var.vpc_id

  # Attached to EKS cluster and worker launch template in the EKS module.
  # Checkov cannot reliably resolve this cross-module attachment.
  #checkov:skip=CKV2_AWS_5:Attached to EKS cluster and worker launch template through module outputs.

  tags = {
    Name = "${local.name_prefix}-eks-cluster-sg"
  }
}

# EKS Worker Node Security Group
resource "aws_security_group" "eks_nodes" {
  name        = "${local.name_prefix}-eks-nodes-sg"
  description = "Security group for EKS worker nodes"
  vpc_id      = var.vpc_id

  # Attached through the EKS launch template.
  #checkov:skip=CKV2_AWS_5:Attached to EKS worker instances through the EKS launch template.

  tags = {
    Name                                        = "${local.name_prefix}-eks-nodes-sg"
    "karpenter.sh/discovery"                    = var.cluster_name
    "kubernetes.io/cluster/${var.cluster_name}" = "owned"
  }
}

# Worker nodes communicate with each other
resource "aws_security_group_rule" "nodes_self_ingress" {
  type                     = "ingress"
  description              = "Allow communication between worker nodes"
  from_port                = 0
  to_port                  = 0
  protocol                 = "-1"
  security_group_id        = aws_security_group.eks_nodes.id
  source_security_group_id = aws_security_group.eks_nodes.id
}

# Allow worker nodes to access Kubernetes API
resource "aws_security_group_rule" "cluster_from_nodes" {
  type                     = "ingress"
  description              = "Allow worker nodes to access Kubernetes API"
  from_port                = 443
  to_port                  = 443
  protocol                 = "tcp"
  security_group_id        = aws_security_group.eks_cluster.id
  source_security_group_id = aws_security_group.eks_nodes.id
}

# Allow EKS control plane to communicate with worker nodes
resource "aws_security_group_rule" "nodes_from_cluster" {
  type                     = "ingress"
  description              = "Allow EKS control plane to communicate with worker nodes"
  from_port                = 1025
  to_port                  = 65535
  protocol                 = "tcp"
  security_group_id        = aws_security_group.eks_nodes.id
  source_security_group_id = aws_security_group.eks_cluster.id
}

# Allow HTTPS from EKS control plane to worker nodes
resource "aws_security_group_rule" "nodes_from_cluster_https" {
  type                     = "ingress"
  description              = "Allow HTTPS from EKS control plane to worker nodes"
  from_port                = 443
  to_port                  = 443
  protocol                 = "tcp"
  security_group_id        = aws_security_group.eks_nodes.id
  source_security_group_id = aws_security_group.eks_cluster.id
}

# EKS control plane outbound traffic to worker nodes
resource "aws_security_group_rule" "eks_cluster_egress_nodes" {
  type                     = "egress"
  description              = "Allow EKS control plane communication with worker nodes"
  from_port                = 1025
  to_port                  = 65535
  protocol                 = "tcp"
  security_group_id        = aws_security_group.eks_cluster.id
  source_security_group_id = aws_security_group.eks_nodes.id
}

resource "aws_security_group_rule" "eks_cluster_egress_nodes_https" {
  type                     = "egress"
  description              = "Allow HTTPS from EKS control plane to worker nodes"
  from_port                = 443
  to_port                  = 443
  protocol                 = "tcp"
  security_group_id        = aws_security_group.eks_cluster.id
  source_security_group_id = aws_security_group.eks_nodes.id
}

# Worker nodes outbound HTTPS for AWS APIs and image registries
resource "aws_security_group_rule" "eks_nodes_egress_https" {
  type              = "egress"
  description       = "Allow HTTPS outbound traffic"
  from_port         = 443
  to_port           = 443
  protocol          = "tcp"
  security_group_id = aws_security_group.eks_nodes.id
  cidr_blocks       = ["0.0.0.0/0"]
}

# Worker nodes DNS UDP
resource "aws_security_group_rule" "eks_nodes_egress_dns_udp" {
  type              = "egress"
  description       = "Allow DNS UDP to VPC"
  from_port         = 53
  to_port           = 53
  protocol          = "udp"
  security_group_id = aws_security_group.eks_nodes.id
  cidr_blocks       = [var.vpc_cidr]
}

# Worker nodes DNS TCP
resource "aws_security_group_rule" "eks_nodes_egress_dns_tcp" {
  type              = "egress"
  description       = "Allow DNS TCP to VPC"
  from_port         = 53
  to_port           = 53
  protocol          = "tcp"
  security_group_id = aws_security_group.eks_nodes.id
  cidr_blocks       = [var.vpc_cidr]
}

# Worker node outbound traffic to other worker nodes
resource "aws_security_group_rule" "eks_nodes_egress_self" {
  type                     = "egress"
  description              = "Allow worker node communication"
  from_port                = 0
  to_port                  = 0
  protocol                 = "-1"
  security_group_id        = aws_security_group.eks_nodes.id
  source_security_group_id = aws_security_group.eks_nodes.id
}


# Jenkins EC2 Security Group
resource "aws_security_group" "jenkins" {
  name        = "${local.name_prefix}-jenkins-sg"
  description = "Security group for Jenkins EC2"
  vpc_id      = var.vpc_id

  # Attached to Jenkins EC2 through module.jenkins_ec2.
  #checkov:skip=CKV2_AWS_5:Attached to Jenkins EC2 through module.jenkins_ec2 security_group_id.

  tags = {
    Name = "${local.name_prefix}-jenkins-sg"
  }
}

# Jenkins outbound HTTPS
resource "aws_security_group_rule" "jenkins_egress_https" {
  type              = "egress"
  description       = "Allow Jenkins HTTPS access to GitHub, AWS and external services"
  from_port         = 443
  to_port           = 443
  protocol          = "tcp"
  security_group_id = aws_security_group.jenkins.id
  cidr_blocks       = ["0.0.0.0/0"]
}

# Jenkins DNS UDP
resource "aws_security_group_rule" "jenkins_egress_dns_udp" {
  type              = "egress"
  description       = "Allow Jenkins DNS UDP to VPC"
  from_port         = 53
  to_port           = 53
  protocol          = "udp"
  security_group_id = aws_security_group.jenkins.id
  cidr_blocks       = [var.vpc_cidr]
}

# Jenkins DNS TCP
resource "aws_security_group_rule" "jenkins_egress_dns_tcp" {
  type              = "egress"
  description       = "Allow Jenkins DNS TCP to VPC"
  from_port         = 53
  to_port           = 53
  protocol          = "tcp"
  security_group_id = aws_security_group.jenkins.id
  cidr_blocks       = [var.vpc_cidr]
}
