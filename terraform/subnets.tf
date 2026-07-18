# subnets.tf
# --------------------------------------------------------------------
# WHAT: Looks up the AZs in the region and creates the public and
#       private subnets — one of each per AZ.
# WHY : Spreading subnets across at least two AZs is the foundation of
#       High Availability: if one AZ fails, the other keeps serving.
# --------------------------------------------------------------------

# Ask AWS which Availability Zones are usable in the chosen region.
data "aws_availability_zones" "available" {
  state = "available" # Only AZs we are actually allowed to use.
}

# PUBLIC subnets — one per AZ. Resources here can have public IPs
# (Bastion Host, NAT Gateways, and the Load Balancer live here).
resource "aws_subnet" "public" {
  count                   = local.az_count
  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.public_subnet_cidrs[count.index]
  availability_zone       = data.aws_availability_zones.available.names[count.index]
  map_public_ip_on_launch = true # Auto-assign a public IP to instances launched here.

  tags = {
    Name = "${var.project_name}-public-${data.aws_availability_zones.available.names[count.index]}"
    Tier = "public"
  }
}

# PRIVATE subnets — one per AZ. No direct internet access
# (Web App servers and the RDS database live here).
resource "aws_subnet" "private" {
  count             = local.az_count
  vpc_id            = aws_vpc.main.id
  cidr_block        = var.private_subnet_cidrs[count.index]
  availability_zone = data.aws_availability_zones.available.names[count.index]
  # No public IPs here — that is the whole point of a private subnet.

  tags = {
    Name = "${var.project_name}-private-${data.aws_availability_zones.available.names[count.index]}"
    Tier = "private"
  }
}
