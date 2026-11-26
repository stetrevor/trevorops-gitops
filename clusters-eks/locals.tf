locals {
  env_config = {
    production = {
      single_nat_gateway     = false # One NAT Gateway per AZ (survives single-AZ outage)
      one_nat_gateway_per_az = true
    }
    portfolio = {
      single_nat_gateway     = true # Saves ~$32/mo during 48h burst
      one_nat_gateway_per_az = false
    }
  }

  cfg = local.env_config[var.environment]
}
