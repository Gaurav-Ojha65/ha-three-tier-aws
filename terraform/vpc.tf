# vpc.tf
# --------------------------------------------------------------------
# WHAT: The custom VPC and the Internet Gateway.
# WHY : The VPC is the isolated private network that contains ALL other
#       resources. The Internet Gateway is what lets resources in PUBLIC
#       subnets reach (and be reached from) the public internet.
# --------------------------------------------------------------------

# The Virtual Private Cloud — our own isolated network inside AWS.
resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true # Allow DNS resolution inside the VPC (needed to resolve the RDS endpoint, etc.).
  enable_dns_hostnames = true # Give instances DNS names; required by some AWS features.

  tags = {
    Name = "${var.project_name}-vpc"
  }
}

# The Internet Gateway (IGW) — the door between the VPC and the internet.
resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id # Attach the IGW to our VPC.

  tags = {
    Name = "${var.project_name}-igw"
  }
}
