variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "github_owner" {
  type    = string
  default = "stetrevor"
}

variable "github_repo" {
  type    = string
  default = "trevorops-gitops"
}

variable "ssm_github_token_path" {
  type    = string
  default = "/learn-auth/prod/GITHUB_TOKEN"
}
