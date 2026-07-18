# nat.tf
# --------------------------------------------------------------------
# WHAT: Elastic IPs and NAT Gateways.
# WHY : Instances in PRIVATE subnets have no public IP, so they cannot
#       reach the internet directly. A NAT Gateway (which lives in a
#       PUBLIC subnet) lets them make OUTBOUND connections — e.g. to
#       run `apt install nginx` — while staying unreachable from the
#       internet on the INBOUND side.
# --------------------------------------------------------------------

# A NAT Gateway needs a static public IP — that is what an Elastic IP is.
resource "aws_eip" "nat" {
  count  = local.nat_count
  domain = "vpc" # Modern replacement for the old `vpc = true` argument.

  tags = {
    Name = "${var.project_name}-nat-eip-${count.index + 1}"
  }

  # NAT relies on the IGW existing; stating the dependency avoids races.
  depends_on = [aws_internet_gateway.main]
}

# The NAT Gateway(s). Placed in PUBLIC subnets because they must talk
# to the Internet Gateway.
resource "aws_nat_gateway" "main" {
  count         = local.nat_count
  allocation_id = aws_eip.nat[count.index].id
  # one_nat_per_az = true  -> one NAT in each public subnet.
  # one_nat_per_az = false -> the single NAT goes in the first public subnet.
  subnet_id = aws_subnet.public[count.index].id

  tags = {
    Name = "${var.project_name}-nat-${count.index + 1}"
  }

  depends_on = [aws_internet_gateway.main]
}
