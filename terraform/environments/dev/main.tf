
locals {
  cluster_name        = "${var.project_name}-${var.environment}-eks"
  ecr_repository_name = var.project_name
}

module "vpc" {
  source = "../../modules/vpc"

  project_name            = var.project_name
  environment             = var.environment
  vpc_cidr                = var.vpc_cidr
  cluster_name            = local.cluster_name
  az_count                = var.az_count
  single_nat_gateway      = var.single_nat_gateway
  availability_zone_names = var.availability_zone_names
}

module "iam" {
  source = "../../modules/iam"

  project_name        = var.project_name
  environment         = var.environment
  aws_region          = var.aws_region
  ecr_repository_name = local.ecr_repository_name
}

module "security_groups" {
  source = "../../modules/security-groups"

  project_name = var.project_name
  environment  = var.environment
  vpc_id       = module.vpc.vpc_id
  cluster_name = local.cluster_name
  vpc_cidr     = var.vpc_cidr
}

module "ecr" {
  source = "../../modules/ecr"

  project_name    = var.project_name
  environment     = var.environment
  repository_name = local.ecr_repository_name
}

module "eks" {
  source = "../../modules/eks"

  project_name     = var.project_name
  environment      = var.environment
  cluster_version  = var.cluster_version
  cluster_role_arn = module.iam.eks_cluster_role_arn

  eks_authentication_mode                         = "API_AND_CONFIG_MAP"
  eks_bootstrap_cluster_creator_admin_permissions = true
  cluster_endpoint_private_access                 = true
  cluster_endpoint_public_access                  = true
  cluster_endpoint_public_access_cidrs            = var.cluster_endpoint_public_access_cidrs
  cluster_log_types = [
    "api",
    "audit",
    "authenticator",
    "controllerManager",
    "scheduler"
  ]

  private_subnet_ids        = module.vpc.private_subnet_ids
  cluster_security_group_id = module.security_groups.eks_cluster_security_group_id
  node_security_group_id    = module.security_groups.eks_node_security_group_id

  node_role_arn        = module.iam.eks_node_role_arn
  node_instance_types  = var.node_instance_types
  node_capacity_type   = "ON_DEMAND"
  node_ami_type        = "AL2023_x86_64_STANDARD"
  node_desired_size    = var.node_desired_size
  node_min_size        = var.node_min_size
  node_max_size        = var.node_max_size
  node_max_unavailable = 1

  node_device_name                  = "/dev/xvda"
  node_volume_size                  = 30
  node_volume_type                  = "gp3"
  node_volume_encrypted             = true
  node_volume_delete_on_termination = true

  node_metadata_http_endpoint = "enabled"
  node_metadata_http_tokens   = "required"
  node_metadata_hop_limit     = 1

  kms_enable_key_rotation = true
  kms_deletion_window     = 30

  addon_conflict_resolution = "OVERWRITE"
  ebs_csi_driver_role_arn   = module.iam.ebs_csi_driver_role_arn
  ebs_csi_service_account   = "ebs-csi-controller-sa"

  depends_on = [
    module.iam
  ]
}

module "jenkins_ec2" {
  source = "../../modules/jenkins-ec2"

  project_name          = var.project_name
  environment           = var.environment
  instance_type         = var.jenkins_instance_type
  subnet_id             = module.vpc.private_subnet_ids[0]
  security_group_id     = module.security_groups.jenkins_security_group_id
  instance_profile_name = module.iam.jenkins_instance_profile_name
  root_volume_size      = var.jenkins_root_volume_size

  depends_on = [
    module.iam
  ]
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

module "aws_load_balancer_controller" {
  source = "../../modules/aws-load-balancer-controller"

  project_name = var.project_name
  environment  = var.environment
  cluster_name = module.eks.cluster_name

  depends_on = [
    module.eks
  ]
}
