# provider.tf
# --------------------------------------------------------------------
# WHAT: Configures the AWS provider (the plugin that talks to AWS APIs).
# WHY : Terraform needs to know WHICH region to create resources in.
#       Credentials are intentionally NOT written here (see note) so
#       that secrets never end up in source control.
# --------------------------------------------------------------------

provider "aws" {
  # Region comes from a variable so you can deploy the same code to any
  # region without editing this file.
  region = var.aws_region

  # NOTE ON CREDENTIALS (IMPORTANT):
  # We do NOT hard-code access_key / secret_key here. The AWS provider
  # automatically discovers credentials in this order:
  #   1. Env vars   AWS_ACCESS_KEY_ID / AWS_SECRET_ACCESS_KEY
  #   2. Shared file ~/.aws/credentials  (created by running `aws configure`)
  #   3. An IAM role (if run from an EC2 instance / CI runner)
  # This keeps long-lived secrets out of the codebase and out of Git.

  # Tags applied to EVERY resource that supports tagging — one central
  # place instead of repeating tags on each resource.
  default_tags {
    tags = local.common_tags
  }
}
