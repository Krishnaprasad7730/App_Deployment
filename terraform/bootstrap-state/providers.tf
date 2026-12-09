provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project   = "App_Deployment"
      ManagedBy = "Terraform"
      Purpose   = "Terraform Remote State"
    }
  }
}
