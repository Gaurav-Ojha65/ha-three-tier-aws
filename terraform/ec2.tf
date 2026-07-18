# ec2.tf
# --------------------------------------------------------------------
# WHAT: Finds the latest Ubuntu AMI and launches the Bastion Host
#       (public) and the Web Application instances (private).
# WHY : The bastion is a hardened jump box for SSH access into the
#       private tier. The web instances actually run Nginx + the app and
#       are deliberately kept off the public internet.
# --------------------------------------------------------------------

# Look up the newest Ubuntu 22.04 LTS image published by Canonical.
# Using a data source means you always get an up-to-date, region-correct AMI.
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical's official AWS account ID.

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# ---- Bastion Host (public subnet, has a public IP) ----
resource "aws_instance" "bastion" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.public[0].id # first public subnet.
  key_name                    = aws_key_pair.main.key_name
  vpc_security_group_ids      = [aws_security_group.bastion.id]
  associate_public_ip_address = true # needs a public IP so you can SSH in.

  tags = {
    Name = "${var.project_name}-bastion"
    Role = "bastion"
  }
}

# ---- Web Application instances (private subnets, NO public IP) ----
resource "aws_instance" "web" {
  count         = var.web_instance_count
  ami           = data.aws_ami.ubuntu.id
  instance_type = var.instance_type
  # Spread instances across the private subnets/AZs in round-robin fashion.
  subnet_id              = aws_subnet.private[count.index % local.az_count].id
  key_name               = aws_key_pair.main.key_name
  vpc_security_group_ids = [aws_security_group.web.id]

  tags = {
    Name = "${var.project_name}-web-${count.index + 1}"
    Role = "web"
  }
}
