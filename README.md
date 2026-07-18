# Highly Available Three-Tier AWS Infrastructure — Terraform + Ansible

Provision a secure, highly available **three-tier** AWS environment with **Terraform**, then configure the servers and deploy the app with **Ansible**. This is a complete, end-to-end DevOps workflow: Infrastructure as Code + Configuration Management.

---

## Table of Contents

1. [Project Overview](#1-project-overview)
2. [Architecture Diagram](#2-architecture-diagram)
3. [AWS Services Used](#3-aws-services-used)
4. [Folder Structure](#4-folder-structure)
5. [Prerequisites (software on your laptop)](#5-prerequisites-software-on-your-laptop)
6. [Configuration & Credentials](#6-configuration--credentials-the-only-things-you-must-fill-in)
7. [Terraform: Initialize & Deploy](#7-terraform-initialize--deploy)
8. [Ansible: Configure & Deploy the App](#8-ansible-configure--deploy-the-app)
9. [Deployment Verification](#9-deployment-verification)
10. [Project Demonstration](#10-project-demonstration)
11. [Tear Down (avoid charges)](#11-tear-down-avoid-charges)
12. [Challenges / Issues Encountered](#12-challenges--issues-encountered)
13. [Cost & Security Notes](#13-cost--security-notes)

---

## 1. Project Overview

This project builds a classic **three-tier architecture**:

- **Web / Presentation tier** — an **Application Load Balancer (ALB)** as the single public entry point.
- **Application tier** — **EC2** web servers in **private** subnets running **Nginx** + a sample app (configured by Ansible).
- **Data tier** — an **Amazon RDS for MySQL** database in **private** subnets.

Supporting pieces: a custom **VPC**, **public/private subnets across two Availability Zones**, an **Internet Gateway**, **NAT Gateway(s)**, route tables, a **Bastion Host** for secure SSH, and tightly scoped **Security Groups**.

**Terraform** provisions every AWS resource. **Ansible** then logs into the private web servers (through the bastion), installs Nginx, deploys the web page, installs the MySQL client, and verifies the servers can reach the database.

---

## 2. Architecture Diagram

![Architecture](docs/architecture.png)


**Traffic flow:** `Internet → ALB (public subnets) → Web EC2 (private subnets) → RDS MySQL (private subnets)`
**Admin flow:** `You → Bastion Host (public subnet) → Web EC2 (private subnets)`
**Outbound from private tier:** `Web EC2 → NAT Gateway → Internet Gateway → Internet` (for package installs/updates)

---
## AWS Console Overview


The following screenshots show the AWS infrastructure provisioned using Terraform.

## VPC Resource Map

![VPC Resource Console](<Console_Image/VPC Resource Console.png>)
This resource map shows the complete AWS network architecture created using Terraform, including the custom VPC, four subnets (2 public and 2 private), route tables, Internet Gateway, and two NAT Gateways across two Availability Zones.


## 3. AWS Services Used

| Service | Purpose in this project |
|---|---|
| **VPC** | Isolated custom network (`172.16.0.0/16`) that contains everything |
| **Subnets** | 2 public + 2 private, spread across 2 Availability Zones (HA) |
| **Internet Gateway** | Inbound/outbound internet access for the public subnets |
| **NAT Gateway + Elastic IP** | Lets private instances reach the internet outbound only |
| **Route Tables** | Public → IGW, Private → NAT; associated per subnet |
| **Security Groups** | Least-privilege virtual firewalls between every tier |
| **EC2 (Bastion)** | Secure SSH jump box in a public subnet |
| **EC2 (Web servers)** | Application servers in private subnets, running Nginx |
| **Application Load Balancer** | Distributes HTTP traffic across web servers in both AZs |
| **Target Group + Health Check** | Pool of web servers; only healthy ones receive traffic |
| **Amazon RDS (MySQL)** | Managed MySQL database in private subnets |
| **EC2 Key Pair** | Your SSH public key, uploaded by Terraform |

**Tools:** Terraform (provisioning), Ansible (configuration & deployment).

---

## 4. Folder Structure

```
ha-three-tier-aws/
├── README.md                         # This file
├── .gitignore                        # Keeps secrets & generated files out of Git
│
├── terraform/                        # ── Infrastructure as Code ──
│   ├── versions.tf                   # Terraform & provider version pins
│   ├── provider.tf                   # AWS provider (region, credential note)
│   ├── variables.tf                  # All input variables (documented)
│   ├── terraform.tfvars.example      # Copy → terraform.tfvars, then fill in
│   ├── locals.tf                     # Shared computed values (tags, AZ/NAT math)
│   ├── vpc.tf                        # VPC + Internet Gateway
│   ├── subnets.tf                    # Public & private subnets across AZs
│   ├── nat.tf                        # Elastic IPs + NAT Gateway(s)
│   ├── route_tables.tf               # Public & private route tables + associations
│   ├── security_groups.tf            # ALB / Bastion / Web / DB security groups
│   ├── key_pair.tf                   # Uploads your SSH public key
│   ├── ec2.tf                        # Bastion + Web instances (+ Ubuntu AMI lookup)
│   ├── alb.tf                        # ALB, target group, health check, listener
│   ├── rds.tf                        # RDS MySQL + DB subnet group
│   ├── ansible_inventory.tf          # Auto-writes ../ansible/inventory/hosts.ini
│   └── outputs.tf                    # ALB URL, bastion IP, RDS endpoint, etc.
│
├── ansible/                          # ── Configuration Management ──
│   ├── ansible.cfg                   # Inventory path, SSH key, connection tuning
│   ├── site.yml                      # Main playbook (common → nginx → mysql_client)
│   ├── group_vars/
│   │   └── all.yml                   # Vars for all hosts (password stays empty here)
│   ├── inventory/
│   │   ├── hosts.ini.example         # Sample inventory (shows the structure)
│   │   └── hosts.ini                 # GENERATED by Terraform (not committed)
│   └── roles/
│       ├── common/
│       │   └── tasks/main.yml        # apt update + base packages
│       ├── nginx/
│       │   ├── tasks/main.yml        # Install/configure Nginx, deploy the page
│       │   ├── handlers/main.yml     # Reload Nginx on config change
│       │   ├── defaults/main.yml     # web_root, site name
│       │   └── templates/
│       │       ├── index.html.j2     # Sample page (shows host + IP + DB endpoint)
│       │       └── site.conf.j2      # Nginx server block
│       └── mysql_client/
│           ├── tasks/main.yml        # Install MySQL client + verify RDS connectivity
│           └── defaults/main.yml     # rds_port default
│
├── scripts/
│   └── deploy.sh                     # OPTIONAL: runs Terraform then Ansible in one go
│
└── docs/
    └── architecture.png              # The architecture diagram shown above
```

---

## 5. Prerequisites (software on your laptop)

Install these once. Versions shown are known-good minimums.

| Tool | Version | Install / Check |
|---|---|---|
| **Terraform** | ≥ 1.5 | https://developer.hashicorp.com/terraform/install · `terraform version` |
| **AWS CLI** | v2 | https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html · `aws --version` |
| **Ansible** | ≥ 2.14 (ansible-core) | `pipx install ansible` or `pip install ansible` · `ansible --version` |
| **OpenSSH client** | any | Pre-installed on macOS/Linux; on Windows use WSL or Git Bash · `ssh -V` |

You also need an **AWS account** and an **IAM user** with permissions to create VPC, EC2, ELB, and RDS resources (the `AdministratorAccess` policy is simplest for a personal learning account).

> **Windows users:** run everything from **WSL (Ubuntu)** or **Git Bash**. Ansible and the SSH ProxyCommand tunnel behave best on a Unix-like shell.

---

## 6. Configuration & Credentials (the only things you must fill in)

There is **nothing hard-coded** and **no secret committed anywhere**. You provide four things:

## 6.1 AWS credentials — via the AWS CLI (recommended, never in code)

```bash
aws configure
# AWS Access Key ID     : <from IAM console → Security credentials>
# AWS Secret Access Key : <shown once when you create the access key>
# Default region name   : us-east-1        (match aws_region in tfvars)
# Default output format  : json
```

This writes `~/.aws/credentials`, which Terraform reads automatically. **Do not** put keys in any `.tf` file.

*(Temporary/alternative option: instead of `aws configure`, you can export env vars for the session:)*
```bash
export AWS_ACCESS_KEY_ID="AKIA...."
export AWS_SECRET_ACCESS_KEY="....."
export AWS_DEFAULT_REGION="us-east-1"
```

## 6.2 An SSH key pair — generated locally

```bash
ssh-keygen -t ed25519 -f ~/.ssh/ha3tier_key -C "ha-3tier"
# Press Enter twice for no passphrase (simplest for automation).
# This creates:
#   ~/.ssh/ha3tier_key      (PRIVATE key — keep secret, used by Ansible)
#   ~/.ssh/ha3tier_key.pub  (PUBLIC key — Terraform uploads this to AWS)
```

## 6.3 Your project variables — copy the example and edit

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
```

Open `terraform.tfvars` and set the two **REQUIRED** placeholders:

| Variable | What to put | How to find it |
|---|---|---|
| `allowed_ssh_cidr` | Your public IP + `/32`, e.g. `203.0.113.10/32` | `curl ifconfig.me` then add `/32` |
| `db_password` | A strong password (≥ 8 chars) for the MySQL master user | You choose it; keep it secret |

Everything else already has sensible defaults (region, CIDRs, instance sizes, key paths). Adjust only if you want to.

> `terraform.tfvars` and your SSH keys are already listed in `.gitignore`, so they will **not** be pushed to GitHub.

## 6.4 (Optional) The DB password for Ansible

The DB connectivity check needs the same password. Two clean options:

- Pass it at runtime: `ansible-playbook site.yml -e "db_password=YOURPASS"` (used below), or
- Encrypt it with `ansible-vault` for real projects.

It is **never written to disk in plaintext** by this project.

---

## 7. Terraform: Initialize & Deploy

From the `terraform/` folder:

```bash
cd terraform

# 1) Download the AWS + local providers and prepare the working directory.
terraform init

# 2) (Recommended) Preview exactly what will be created. Nothing is built yet.
terraform plan

# 3) Build everything. Type "yes" when prompted.
terraform apply
```

When `apply` finishes you'll see the **outputs**, and Terraform will have **auto-generated** `../ansible/inventory/hosts.ini` with the live IPs and the bastion SSH tunnel already configured.

View outputs any time:
```bash
terraform output                 # all outputs
terraform output alb_dns_name    # just the app URL
```

> ⏱️ RDS takes several minutes to create — a longer `apply` is normal.

---

## 8. Ansible: Configure & Deploy the App

The web servers are in **private** subnets, so Ansible reaches them **through the bastion** — that tunnel is already baked into the generated inventory.

From the `ansible/` folder:

```bash
cd ../ansible

# (Optional) confirm Ansible can reach every web host through the bastion:
ansible web -m ping

# Run the full playbook. Pass the DB password so the connectivity check runs.
ansible-playbook site.yml -e "db_password=YOUR_DB_PASSWORD"
```

What the playbook does, in order:
1. **common** — refreshes apt cache, installs base utilities.
2. **nginx** — installs Nginx, deploys the sample page, configures the server block, removes the default site, starts & enables Nginx.
3. **mysql_client** — installs the MySQL client and runs `SELECT 1;` against RDS to prove connectivity.

> **One command for everything:** from the project root you can instead run `bash scripts/deploy.sh`, which does `terraform apply` → waits for boot → `ansible-playbook` and prints the URL.

## Ansible Deployment

![Ansible Playbook](Console_Image/Ansible.png)

This screenshot shows the successful execution of the Ansible playbook used to configure the web servers. The playbook installed Nginx, deployed the sample web application, configured the web server, installed the MySQL client, and verified connectivity with the Amazon RDS database. The PLAY RECAP confirms that both web servers were configured successfully with no unreachable hosts or failed tasks.

---

## 9. Deployment Verification

Run these to confirm each requirement is met.

**a) Infrastructure provisioned (Terraform)**
```bash
cd terraform && terraform output
```
All outputs present, no errors → infra is up.

**b) App reachable through the Load Balancer**
```bash
echo "http://$(terraform output -raw alb_dns_name)"
```
Open that URL in a browser. Refresh a few times — the **host/IP shown changes** as the ALB rotates between AZs. (Allow ~1 minute after Ansible for health checks to pass.)

**c) Bastion can reach the private web servers**
```bash
# SSH into the bastion:
ssh -i ~/.ssh/ha3tier_key ubuntu@$(terraform output -raw bastion_public_ip)
# From the bastion, SSH into a private web server (use an IP from web_private_ips):
ssh ubuntu@<WEB_PRIVATE_IP>
```

**d) Web server can talk to MySQL**
The `mysql_client` role prints `DB connection OK — SELECT 1 succeeded.` in the Ansible output when it can reach RDS. You can also test manually from a web server:
```bash
mysql -h <RDS_ENDPOINT> -u admin -p -e "SELECT VERSION();"
```

**e) Target group health**
AWS Console → EC2 → Target Groups → `ha-3tier-tg` → **Targets** tab → both should be **healthy**.

**f) Nginx running**
On a web server: `systemctl status nginx` → `active (running)`.


## AWS Console Verification

## VPC
![VPC](Console_Image/VPC.png)

This screenshot shows the custom VPC (**ha-3tier-vpc**) created using Terraform with the IPv4 CIDR block **172.16.0.0/16**. It serves as the isolated network that hosts all resources in the three-tier architecture.

## Subnets
![Subnets](Console_Image/Subnets.png)

The infrastructure includes two public and two private subnets distributed across two Availability Zones to provide high availability.

## Route Tables
![Route Tables](Console_Image/Route_Tables.png)

Separate public and private route tables manage network traffic. Public subnets route traffic through the Internet Gateway, while private subnets use NAT Gateways for outbound internet access.

## Internet Gateway
![Internet gateways](<Console_Image/Internet Gateways.png>)

This screenshot shows the Internet Gateway attached to the custom VPC. It provides internet connectivity for resources deployed in the public subnets, including the Bastion Host and the Application Load Balancer.

## NAT Gateways
![NAT Gateways](<Console_Image/NAT Gateways.png>)

This screenshot shows the two NAT Gateways created using Terraform. Each NAT Gateway is deployed in a separate public subnet, providing secure outbound internet access for the EC2 instances in the corresponding private subnet. This architecture improves availability by avoiding dependence on a single Availability Zone.

## Security Groups
![Security Groups](<Console_Image/Security Groups.png>)

This screenshot shows the security groups created for the project. Separate security groups are used for the Application Load Balancer, Bastion Host, Web Servers, and Amazon RDS, following the principle of least privilege.

## EC2 Instances
![Ec2 Instances](<Console_Image/EC2 Instances.png>)

This screenshot shows the EC2 instances created using Terraform, including one Bastion Host in the public subnet and two web servers deployed in private subnets across different Availability Zones.

## Application Load Balancer
![Application Load Balancer](<Console_Image/Application Load Balancer.png>) ![Load Balancer](<Console_Image/Load Balancer Detail.png>)

This screenshot shows the Application Load Balancer created using Terraform. It is an Internet-facing Application Load Balancer that distributes incoming HTTP traffic across the two web servers deployed in different Availability Zones, ensuring high availability and load balancing.

## Target Group
![Target Groups](<Console_Image/Target Groups.png>)

This screenshot shows the target group associated with the Application Load Balancer. Both web servers are registered as healthy targets, confirming that the load balancer can successfully route traffic to the application instances.

## Amazon RDS
![Amazon RDS](Console_Image/RDS.png)

This screenshot shows the Amazon RDS MySQL database deployed using Terraform. The database is in the **Available** state and serves as the data tier of the three-tier architecture. It is deployed in private subnets and is accessible only from the web servers through the configured security groups, ensuring secure database access.


---

## Application Verification
![Application](Console_Image/Application.png)

This screenshot shows the sample web application successfully deployed using Ansible and accessible through the Application Load Balancer. The page displays the private IP address and hostname of the serving web server along with the Amazon RDS endpoint. Refreshing the page routes requests between both web servers, demonstrating successful load balancing and high availability.

---

## 10. Project Demonstration

The screenshots above demonstrate the successful deployment of the AWS infrastructure, configuration using Ansible, and verification of the running application.

---

## 11. Tear Down (avoid charges)

**NAT Gateways and RDS cost money by the hour**, so destroy everything when you're done:

```bash
cd terraform
terraform destroy
# Type "yes" to confirm.
```

This removes every resource this project created. (Your local SSH keys and `~/.aws/credentials` are untouched.)

---

## 12. Challenges / Issues Encountered

Real snags you may hit, and how this project handles or avoids them:

- **Private servers had no internet for `apt install`.** Fixed by routing private subnets through a **NAT Gateway** — Nginx/MySQL-client installs work without exposing the servers.
- **Ansible couldn't reach private hosts directly.** Solved with an **SSH ProxyCommand through the bastion**, generated automatically into the inventory (with `-i` pointing at your key so the tunnel authenticates correctly).
- **Target group showed "unhealthy" at first.** Expected: the ALB health check needs Nginx to be serving `/`. Targets flip to **healthy** a minute after the Ansible run finishes.
- **RDS in one AZ can't be created.** RDS requires a **DB subnet group spanning ≥ 2 AZs**; this is why both private subnets are added to the group.
- **Secrets leaking into Git / state.** `db_password` is `sensitive`, `terraform.tfvars` and keys are git-ignored, and the DB password is **never written to the Ansible inventory** — it's passed at runtime.
- **SSH key not found by the tunnel.** If the ProxyCommand can't authenticate, either confirm `ssh_private_key_path` in `terraform.tfvars` is correct, or run `ssh-add ~/.ssh/ha3tier_key` before the playbook.
- **Perpetual RDS version diff.** If `terraform plan` keeps wanting to change the MySQL version, pin a full minor version (e.g. `db_engine_version = "8.0.39"`).
- **Windows quirks.** The bastion tunnel is unreliable in PowerShell/CMD; use **WSL** or **Git Bash**.

---

## 13. Cost & Security Notes

**Cost (rough, us-east-1, on-demand):** NAT Gateways are the main cost (~\$0.045/hr **each** + data). With `one_nat_per_az = true` you run two. Set `one_nat_per_az = false` to use a single NAT for a cheaper learning setup. RDS `db.t3.micro` and `t3.micro` EC2 are inexpensive but not free forever. **Always `terraform destroy` when finished.**

**Security highlights built in:**
- Web servers and the database have **no public IPs** and live in private subnets.
- The database accepts connections **only from the web tier's security group**.
- SSH to the bastion is limited to **your IP** (`allowed_ssh_cidr`).
- Web servers accept SSH **only from the bastion** and HTTP **only from the ALB**.
- No credentials in code; state and tfvars are git-ignored.

**For production** you would additionally: enable RDS backups + `deletion_protection`, terminate TLS on the ALB (HTTPS via ACM), use SSM Session Manager instead of a bastion, store state in a remote backend (S3 + DynamoDB lock), and manage secrets with AWS Secrets Manager.

---

## 14. Future Enhancements

The current project provides a highly available three-tier AWS infrastructure using Terraform and Ansible. The following enhancements can further improve the solution for production environments.

### 1. Auto Scaling Group (ASG)

- Replace standalone EC2 instances with an Auto Scaling Group.
- Automatically launch or terminate instances based on CPU utilization or traffic.
- Improve application availability and scalability.

### 2. HTTPS using AWS Certificate Manager (ACM)

- Secure the Application Load Balancer with SSL/TLS certificates.
- Redirect all HTTP traffic to HTTPS.
- Improve application security and user trust.

### 3. Domain Integration with Route 53

- Register and configure a custom domain.
- Route traffic through Amazon Route 53.
- Enable DNS-based routing and easier application access.

### 4. AWS WAF Integration

- Protect the application from common web attacks.
- Block malicious requests such as SQL Injection and Cross-Site Scripting (XSS).
- Improve overall application security.

### 5. Monitoring and Alerting

- Integrate Amazon CloudWatch for monitoring EC2, ALB, and RDS.
- Configure CloudWatch Alarms for CPU utilization, memory usage, and storage.
- Send notifications using Amazon SNS.

### 6. CI/CD Pipeline

- Automate infrastructure deployment using GitHub Actions or Jenkins.
- Automatically validate Terraform configuration.
- Deploy infrastructure and configure servers with minimal manual intervention.

### 7. Remote Terraform Backend

- Store Terraform state securely in an Amazon S3 bucket.
- Enable state locking using DynamoDB.
- Support collaborative infrastructure management.

### 8. Secrets Management

- Store database passwords and sensitive configuration in AWS Secrets Manager or AWS Systems Manager Parameter Store.
- Eliminate hardcoded credentials from configuration files.

### 9. Containerization

- Containerize the application using Docker.
- Deploy containers using Amazon ECS or Amazon EKS.
- Improve portability and scalability.

### 10. Cost Optimization

- Implement automatic shutdown of non-production resources.
- Use AWS Cost Explorer and Budgets for cost monitoring.
- Optimize resource utilization to reduce operational costs.

---

## 15. Author

**Name:** Gaurav Ojha

**Project:** Highly Available Three-Tier AWS Infrastructure using Terraform and Ansible

**Technologies:** AWS, Terraform, Ansible, EC2, VPC, ALB, RDS, Nginx, Linux

**GitHub:** https://github.com/Gaurav-Ojha65

**LinkedIn:** https://www.linkedin.com/in/gaurav-ojha18/

*Built as an end-to-end DevOps reference: Terraform for Infrastructure as Code, Ansible for Configuration Management.*
