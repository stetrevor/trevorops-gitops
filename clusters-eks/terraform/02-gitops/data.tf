data "terraform_remote_state" "infra" {
  backend = "s3"

  config = {
    bucket = "trevorops-tfstate-564580819447-us-east-1"
    key    = "learn-auth/clusters-eks/01-infra/terraform.tfstate"
    region = "us-east-1"
  }
}

data "aws_ssm_parameter" "github_token" {
  name            = var.ssm_github_token_path
  with_decryption = true
}
