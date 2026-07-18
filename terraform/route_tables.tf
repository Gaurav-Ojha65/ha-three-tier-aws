# route_tables.tf
# --------------------------------------------------------------------
# WHAT: Route tables that tell traffic where to go, plus the
#       associations that attach them to subnets.
# WHY : A subnet is "public" only because its route table sends
#       0.0.0.0/0 (all internet traffic) to the Internet Gateway.
#       A "private" subnet sends 0.0.0.0/0 to a NAT Gateway instead.
# --------------------------------------------------------------------

# ---- PUBLIC route table (shared by all public subnets) ----
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  # Send ALL non-local traffic straight to the Internet Gateway.
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }

  tags = {
    Name = "${var.project_name}-public-rt" # "RT 1" in the diagram.
  }
}

# Attach the public route table to every public subnet.
resource "aws_route_table_association" "public" {
  count          = local.az_count
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

# ---- PRIVATE route tables (one per AZ) ----
# One table per AZ so each private subnet can use the NAT in its own AZ
# (when one_nat_per_az = true). This keeps traffic in-AZ and highly available.
resource "aws_route_table" "private" {
  count  = local.az_count
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    # Route to the NAT in this AZ if we made one per AZ, else the single NAT.
    nat_gateway_id = aws_nat_gateway.main[var.one_nat_per_az ? count.index : 0].id
  }

  tags = {
    Name = "${var.project_name}-private-rt-${count.index + 1}" # "RT 2" in the diagram.
  }
}

# Attach each private route table to its matching private subnet.
resource "aws_route_table_association" "private" {
  count          = local.az_count
  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private[count.index].id
}
