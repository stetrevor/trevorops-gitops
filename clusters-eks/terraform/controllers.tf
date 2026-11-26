data "aws_ssm_parameter" "cloudflare_token" {
  name            = var.ssm_cloudflare_token_path
  with_decryption = true
}

data "aws_ssm_parameter" "github_token" {
  name            = var.ssm_github_token_path
  with_decryption = true
}

data "cloudflare_zone" "main" {
  filter = {
    name = var.domain_name
  }
}

locals {
  pod_identity_assume_role = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "pods.eks.amazonaws.com" }
      Action    = ["sts:AssumeRole", "sts:TagSession"]
    }]
  })
}

# 2. External Secrets Operator (Pod Identity -> AWS SSM Parameter Store)
resource "aws_iam_role" "eso" {
  name               = "${var.cluster_name}-external-secrets"
  assume_role_policy = local.pod_identity_assume_role
}

resource "aws_iam_role_policy_attachment" "eso_ssm" {
  role       = aws_iam_role.eso.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMReadOnlyAccess"
}

resource "aws_eks_pod_identity_association" "eso" {
  cluster_name    = module.eks.cluster_name
  namespace       = "external-secrets"
  service_account = "external-secrets"
  role_arn        = aws_iam_role.eso.arn
}
