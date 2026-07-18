# outputs.tf
# --------------------------------------------------------------------
# WHAT: Useful values printed after `terraform apply`.
# WHY : Quick access to the things you need next — the URL to test, the
#       bastion IP to SSH into, and the (sensitive) RDS endpoint.
# --------------------------------------------------------------------

output "alb_dns_name" {
  description = "Public URL of the application. Open http://<this> in a browser."
  value       = aws_lb.app.dns_name
}

output "bastion_public_ip" {
  description = "Public IP of the bastion host. SSH: ssh -i ~/.ssh/ha3tier_key ubuntu@<this>"
  value       = aws_instance.bastion.public_ip
}

output "web_private_ips" {
  description = "Private IPs of the web servers (also used by Ansible)."
  value       = aws_instance.web[*].private_ip
}

output "rds_endpoint" {
  description = "RDS MySQL endpoint (host only)."
  value       = aws_db_instance.mysql.address
  sensitive   = true # keep the DB host out of plain console output.
}

output "vpc_id" {
  description = "ID of the created VPC."
  value       = aws_vpc.main.id
}
