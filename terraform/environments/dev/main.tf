locals {
  name_prefix  = "${var.project_name}-${var.environment}"
  cluster_name = "${local.name_prefix}-eks"
}

module "vpc" {
  source = "../../modules/vpc"

  project_name = var.project_name
  environment  = var.environment
  cluster_name = local.cluster_name

  vpc_cidr                = var.vpc_cidr
  az_count                = var.az_count
  availability_zone_names = var.availability_zone_names
  single_nat_gateway      = var.single_nat_gateway
}

module "iam" {
  source = "../../modules/iam"

  project_name        = var.project_name
  environment         = var.environment
  aws_region          = var.aws_region
  ecr_repository_name = var.project_name
}

module "security_groups" {
  source = "../../modules/security-groups"

  project_name = var.project_name
  environment  = var.environment
  vpc_id       = module.vpc.vpc_id
  vpc_cidr     = var.vpc_cidr
  cluster_name = local.cluster_name
}

module "jenkins_ec2" {
  source = "../../modules/jenkins-ec2"

  project_name = var.project_name
  environment  = var.environment

  instance_type = var.jenkins_instance_type

  subnet_id = module.vpc.private_subnet_ids[0]

  security_group_id = module.security_groups.jenkins_security_group_id

  instance_profile_name = module.iam.jenkins_instance_profile_name

  root_volume_size = var.jenkins_root_volume_size
}

module "ecr" {
  source = "../../modules/ecr"

  project_name    = var.project_name
  environment     = var.environment
  repository_name = var.project_name
}

module "eks" {
  source = "../../modules/eks"

  project_name = var.project_name
  environment  = var.environment

  cluster_version = var.cluster_version

  cluster_role_arn = module.iam.eks_cluster_role_arn
  node_role_arn    = module.iam.eks_node_role_arn

  private_subnet_ids = module.vpc.private_subnet_ids

  cluster_security_group_id = module.security_groups.eks_cluster_security_group_id
  node_security_group_id    = module.security_groups.eks_node_security_group_id

  ebs_csi_driver_role_arn              = module.iam.ebs_csi_driver_role_arn
  cluster_endpoint_public_access_cidrs = var.cluster_endpoint_public_access_cidrs

  node_instance_types = var.node_instance_types

  node_desired_size = var.node_desired_size
  node_min_size     = var.node_min_size
  node_max_size     = var.node_max_size
}

module "karpenter" {
  source = "../../modules/karpenter"

  project_name = var.project_name
  environment  = var.environment
  cluster_name = module.eks.cluster_name

  depends_on = [
    module.eks
  ]
}
