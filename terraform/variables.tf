# variables.tf
# --------------------------------------------------------------------
# WHAT: Declares every input variable the project accepts.
# WHY : Keeping all inputs in one file makes the project configurable
#       without touching the resource code. Override these values in
#       `terraform.tfvars` (copy it from terraform.tfvars.example).
# --------------------------------------------------------------------

# ------------------------- General -------------------------

variable "aws_region" {
  description = "AWS region to deploy all resources into."
  type        = string
  default     = "us-east-1" # N. Virginia. Change to a region near you if you prefer.
}

variable "project_name" {
  description = "Short prefix for resource names/tags so everything is easy to find. Keep it <= ~20 chars: it is used in ALB/RDS names that have length limits."
  type        = string
  default     = "ha-3tier"
}

variable "environment" {
  description = "Environment label (dev/stage/prod) added to tags."
  type        = string
  default     = "dev"
}

# ------------------------- Networking -------------------------

variable "vpc_cidr" {
  description = "CIDR block for the whole VPC. 172.16.0.0/16 matches the architecture diagram and gives ~65k addresses."
  type        = string
  default     = "172.16.0.0/16"
}

variable "public_subnet_cidrs" {
  description = "One public subnet CIDR per Availability Zone. The list length also decides how many AZs are used."
  type        = list(string)
  default     = ["172.16.1.0/24", "172.16.2.0/24"]
}

variable "private_subnet_cidrs" {
  description = "One private subnet CIDR per Availability Zone. MUST be the same length as public_subnet_cidrs."
  type        = list(string)
  default     = ["172.16.11.0/24", "172.16.12.0/24"]
}

variable "one_nat_per_az" {
  description = <<-EOT
    true  = one NAT Gateway in EACH AZ  -> highly available, but ~2x NAT cost.
    false = a SINGLE shared NAT Gateway -> cheaper, fine for learning/testing.
    The diagram shows one NAT per AZ, so the default is true.
  EOT
  type        = bool
  default     = true
}

# ------------------------- Compute -------------------------

variable "instance_type" {
  description = "EC2 instance type for the bastion and web servers. t3.micro is small and cheap."
  type        = string
  default     = "t3.micro"
}

variable "web_instance_count" {
  description = "How many web-application EC2 instances to launch (spread across the private subnets/AZs)."
  type        = number
  default     = 2
}

variable "ssh_user" {
  description = "Default OS login user for the chosen AMI. For the Ubuntu image used here this is 'ubuntu'."
  type        = string
  default     = "ubuntu"
}

variable "public_key_path" {
  description = "Path on YOUR machine to the SSH PUBLIC key that Terraform uploads to AWS. Generate with: ssh-keygen -t ed25519 -f ~/.ssh/ha3tier_key"
  type        = string
  default     = "~/.ssh/ha3tier_key.pub"
}

variable "ssh_private_key_path" {
  description = "Path on YOUR machine to the SSH PRIVATE key (matches public_key_path). Baked into the Ansible bastion ProxyCommand so the SSH tunnel uses the right key."
  type        = string
  default     = "~/.ssh/ha3tier_key"
}

variable "allowed_ssh_cidr" {
  description = "CIDR allowed to SSH into the Bastion Host. SET THIS TO YOUR OWN IP, e.g. 203.0.113.10/32 (find it with: curl ifconfig.me). No default so you can't forget."
  type        = string
  # No default on purpose -> forces a conscious, secure choice.
}

# ---------------- Database (Amazon RDS for MySQL) ----------------

variable "db_name" {
  description = "Initial database name created inside the RDS MySQL instance."
  type        = string
  default     = "appdb"
}

variable "db_username" {
  description = "Master username for the RDS MySQL instance."
  type        = string
  default     = "admin"
}

variable "db_password" {
  description = "Master password for RDS MySQL. Set it in terraform.tfvars and NEVER commit that file. Minimum 8 characters."
  type        = string
  sensitive   = true # Hides the value in Terraform CLI output/logs.
  # No default -> you must supply it.
}

variable "db_instance_class" {
  description = "RDS instance size. db.t3.micro is the smallest general-purpose class."
  type        = string
  default     = "db.t3.micro"
}

variable "db_engine_version" {
  description = "MySQL major version for RDS. If you ever see a perpetual plan diff, pin a full minor version (e.g. 8.0.39)."
  type        = string
  default     = "8.0"
}

variable "db_allocated_storage" {
  description = "Storage size for RDS in GB."
  type        = number
  default     = 20
}

variable "db_multi_az" {
  description = "true = RDS runs a standby in a second AZ (HA, higher cost). false = single AZ (cheaper)."
  type        = bool
  default     = false
}
