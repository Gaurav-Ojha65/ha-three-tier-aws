# security_groups.tf
# --------------------------------------------------------------------
# WHAT: Four security groups implementing least-privilege network rules.
# WHY : Security Groups are stateful virtual firewalls. We open only the
#       EXACT ports each tier needs, and we reference OTHER security
#       groups (not IP ranges) so the rules stay correct even as private
#       IPs change:
#         Internet -> ALB       (port 80)
#         ALB      -> Web        (port 80)
#         Bastion  -> Web        (port 22, SSH)
#         Web      -> Database    (port 3306, MySQL)
#         Your IP  -> Bastion     (port 22, SSH)
# --------------------------------------------------------------------

# ---- ALB security group: the public entry point ----
resource "aws_security_group" "alb" {
  name        = "${var.project_name}-alb-sg"
  description = "Allow HTTP from the internet to the load balancer"
  vpc_id      = aws_vpc.main.id

  # Anyone on the internet may reach the ALB on port 80 (HTTP).
  ingress {
    description = "HTTP from internet"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # ALB may talk out to anywhere (it forwards traffic to the web tier).
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1" # -1 means "all protocols".
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${var.project_name}-alb-sg" }
}

# ---- Bastion security group: your SSH jump box ----
resource "aws_security_group" "bastion" {
  name        = "${var.project_name}-bastion-sg"
  description = "Allow SSH from your IP only"
  vpc_id      = aws_vpc.main.id

  # Only YOUR IP (var.allowed_ssh_cidr) may SSH to the bastion.
  ingress {
    description = "SSH from admin IP"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.allowed_ssh_cidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${var.project_name}-bastion-sg" }
}

# ---- Web security group: the application tier ----
resource "aws_security_group" "web" {
  name        = "${var.project_name}-web-sg"
  description = "Allow HTTP from ALB and SSH from Bastion"
  vpc_id      = aws_vpc.main.id

  # Web servers accept HTTP ONLY from the load balancer (not the public).
  ingress {
    description     = "HTTP from ALB"
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id] # reference a SG, not an IP.
  }

  # Web servers accept SSH ONLY from the bastion host.
  ingress {
    description     = "SSH from Bastion"
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [aws_security_group.bastion.id]
  }

  # Outbound anywhere (needed to reach the NAT for updates and to reach RDS).
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${var.project_name}-web-sg" }
}

# ---- Database security group: the data tier ----
resource "aws_security_group" "db" {
  name        = "${var.project_name}-db-sg"
  description = "Allow MySQL from the web tier only"
  vpc_id      = aws_vpc.main.id

  # MySQL (3306) reachable ONLY from the web servers' security group.
  ingress {
    description     = "MySQL from web tier"
    from_port       = 3306
    to_port         = 3306
    protocol        = "tcp"
    security_groups = [aws_security_group.web.id]
  }

  # Egress left open (RDS manages its own outbound needs; harmless here).
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${var.project_name}-db-sg" }
}
