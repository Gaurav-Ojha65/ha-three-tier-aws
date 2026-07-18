# locals.tf
# --------------------------------------------------------------------
# WHAT: Computed values reused across the configuration.
# WHY : DRY (Don't Repeat Yourself). Define tags and small bits of math
#       once, then reference them everywhere instead of copy-pasting.
# --------------------------------------------------------------------

locals {
  # Tags stamped onto every resource (via the provider's default_tags).
  common_tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "Terraform"
  }

  # Number of AZs to use = number of public subnet CIDRs supplied.
  az_count = length(var.public_subnet_cidrs)

  # How many NAT gateways to create, based on the HA toggle.
  # true  -> one per AZ (az_count NATs);  false -> a single shared NAT.
  nat_count = var.one_nat_per_az ? local.az_count : 1
}
