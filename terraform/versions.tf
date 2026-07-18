# versions.tf
# --------------------------------------------------------------------
# WHAT: Pins the Terraform core version and the required providers.
# WHY : Version pinning makes the project reproducible. Without it, a
#       newer/older Terraform or AWS provider could change behaviour or
#       resource schemas and break `terraform apply` on another machine.
#       Pinning guarantees everyone runs a compatible toolset.
# --------------------------------------------------------------------

terraform {
  # Require Terraform 1.5+ (but below 2.0) so the language features used
  # here (for-expressions, etc.) are guaranteed to exist.
  required_version = ">= 1.5.0, < 2.0.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws" # Official AWS provider from the Terraform Registry.
      version = "~> 5.0"         # Any 5.x release; avoids surprise breaks from 6.x.
    }

    # Used to write the Ansible inventory file to local disk after the
    # infrastructure is created (see ansible_inventory.tf).
    local = {
      source  = "hashicorp/local"
      version = "~> 2.4"
    }
  }
}
