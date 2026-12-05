data "terraform_remote_state" "dev" {
  backend = "local"

  config = {
    path = "${path.module}/../dev/terraform.tfstate"
  }
}
