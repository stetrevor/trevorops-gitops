terraform {
  required_version = ">= 1.11.0"

  backend "s3" {
    bucket       = "trevorops-tfstate-564580819447-us-east-1"
    key          = "learn-auth/clusters-eks/01-infra/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "~> 5"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project   = "learn-auth"
      ManagedBy = "terraform"
    }
  }
}

provider "cloudflare" {
  api_token = data.aws_ssm_parameter.cloudflare_token.value
}
