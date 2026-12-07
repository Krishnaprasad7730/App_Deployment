provider "aws" {
  region = var.aws_region
}

# Retrieve the existing EKS cluster details
data "aws_eks_cluster" "main" {
  name = data.terraform_remote_state.dev.outputs.eks_cluster_name
}

# Retrieve EKS authentication token
data "aws_eks_cluster_auth" "main" {
  name = data.terraform_remote_state.dev.outputs.eks_cluster_name
}

# Configure Terraform Helm provider
provider "helm" {
  kubernetes = {
    host = data.aws_eks_cluster.main.endpoint

    cluster_ca_certificate = base64decode(
      data.aws_eks_cluster.main.certificate_authority[0].data
    )

    token = data.aws_eks_cluster_auth.main.token
  }
}
