locals {
  name_prefix = "${var.project_name}-${var.environment}"
}

# EKS Cluster Security Group
resource "aws_security_group" "eks_cluster" {
  name        = "${local.name_prefix}-eks-cluster-sg"
  description = "Security group for EKS cluster"
  vpc_id      = var.vpc_id

  tags = {
    Name = "${local.name_prefix}-eks-cluster-sg"
  }
}

# EKS Worker Node Security Group
resource "aws_security_group" "eks_nodes" {
  name        = "${local.name_prefix}-eks-nodes-sg"
  description = "Security group for EKS worker nodes"
  vpc_id      = var.vpc_id

  tags = {
    Name                                        = "${local.name_prefix}-eks-nodes-sg"
    "karpenter.sh/discovery"                    = var.cluster_name
    "kubernetes.io/cluster/${var.cluster_name}" = "owned"
  }
}

# Allow worker nodes to communicate with each other
resource "aws_security_group_rule" "nodes_self_ingress" {
  type                     = "ingress"
  description              = "Allow communication between worker nodes"
  from_port                = 0
  to_port                  = 0
  protocol                 = "-1"
  security_group_id        = aws_security_group.eks_nodes.id
  source_security_group_id = aws_security_group.eks_nodes.id
}

# Allow worker nodes to communicate with EKS control plane
resource "aws_security_group_rule" "cluster_from_nodes" {
  type                     = "ingress"
  description              = "Allow worker nodes to access Kubernetes API"
  from_port                = 443
  to_port                  = 443
  protocol                 = "tcp"
  security_group_id        = aws_security_group.eks_cluster.id
  source_security_group_id = aws_security_group.eks_nodes.id
}

# Allow EKS cluster outbound traffic
resource "aws_security_group_rule" "eks_cluster_egress" {
  type              = "egress"
  description       = "Allow EKS cluster outbound traffic"
  from_port         = 0
  to_port           = 0
  protocol          = "-1"
  security_group_id = aws_security_group.eks_cluster.id
  cidr_blocks       = ["0.0.0.0/0"]
}

# Allow EKS worker nodes outbound traffic
resource "aws_security_group_rule" "eks_nodes_egress" {
  type              = "egress"
  description       = "Allow worker nodes outbound traffic"
  from_port         = 0
  to_port           = 0
  protocol          = "-1"
  security_group_id = aws_security_group.eks_nodes.id
  cidr_blocks       = ["0.0.0.0/0"]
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

# Jenkins Application Load Balancer Security Group
resource "aws_security_group" "jenkins_alb" {
  name        = "${local.name_prefix}-jenkins-alb-sg"
  description = "Security group for Jenkins ALB"
  vpc_id      = var.vpc_id

  ingress {
    description = "HTTPS access"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${local.name_prefix}-jenkins-alb-sg"
  }
}

# Jenkins EC2 Security Group
resource "aws_security_group" "jenkins" {
  name        = "${local.name_prefix}-jenkins-sg"
  description = "Security group for Jenkins EC2"
  vpc_id      = var.vpc_id

  egress {
    description = "Allow outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${local.name_prefix}-jenkins-sg"
  }
}

# Allow ALB traffic to reach Jenkins on port 8080
resource "aws_security_group_rule" "jenkins_from_alb" {
  type                     = "ingress"
  description              = "Allow traffic from ALB to Jenkins"
  from_port                = 8080
  to_port                  = 8080
  protocol                 = "tcp"
  security_group_id        = aws_security_group.jenkins.id
  source_security_group_id = aws_security_group.jenkins_alb.id
}

# Allow ALB outbound traffic to Jenkins on port 8080
resource "aws_security_group_rule" "alb_to_jenkins" {
  type                     = "egress"
  description              = "Allow ALB traffic to Jenkins"
  from_port                = 8080
  to_port                  = 8080
  protocol                 = "tcp"
  security_group_id        = aws_security_group.jenkins_alb.id
  source_security_group_id = aws_security_group.jenkins.id
}
