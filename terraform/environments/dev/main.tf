locals {
  name_prefix = "${var.project_name}-${var.environment}"

  cluster_name = "${local.name_prefix}-eks"
}

module "vpc" {
  source = "../../modules/vpc"

  project_name = var.project_name
  environment  = var.environment
  cluster_name = local.cluster_name

  vpc_cidr = "10.0.0.0/16"
  az_count = 2

  single_nat_gateway = false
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
  vpc_cidr     = "10.0.0.0/16"
  cluster_name = local.cluster_name

}
module "jenkins_ec2" {
  source = "../../modules/jenkins-ec2"

  project_name = var.project_name
  environment  = var.environment

  instance_type = "t3.medium"

  subnet_id = module.vpc.private_subnet_ids[0]

  security_group_id = module.security_groups.jenkins_security_group_id

  instance_profile_name = module.iam.jenkins_instance_profile_name

  root_volume_size = 50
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

  cluster_version = "1.37"

  cluster_role_arn = module.iam.eks_cluster_role_arn
  node_role_arn    = module.iam.eks_node_role_arn

  private_subnet_ids = module.vpc.private_subnet_ids

  cluster_security_group_id = module.security_groups.eks_cluster_security_group_id
  node_security_group_id    = module.security_groups.eks_node_security_group_id

  ebs_csi_driver_role_arn              = module.iam.ebs_csi_driver_role_arn
  cluster_endpoint_public_access_cidrs = var.cluster_endpoint_public_access_cidrs

  node_instance_types = ["t3.medium"]

  node_desired_size = 2
  node_min_size     = 2
  node_max_size     = 4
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
