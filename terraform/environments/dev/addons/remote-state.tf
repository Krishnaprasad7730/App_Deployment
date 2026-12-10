data "terraform_remote_state" "dev" {
  backend = "s3"

  config = {
    bucket = "app-deployment-tfstate-597631670041-ap-south-1"
    key    = "App_Deployment/dev/terraform.tfstate"
    region = "ap-south-1"
  }
}
