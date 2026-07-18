#!/usr/bin/env bash
# deploy.sh
# --------------------------------------------------------------------
# WHAT: One-command helper that runs Terraform, then Ansible.
# WHY : Convenience. After you have filled in terraform.tfvars and
#       generated your SSH key, this performs the whole end-to-end
#       deploy. It is OPTIONAL — you can run every step manually
#       (see the README).
#
# USAGE (from the project root):
#   bash scripts/deploy.sh
# --------------------------------------------------------------------
set -euo pipefail   # stop on: any error, unset variable, or failed pipe.

# Resolve the project root (the folder that contains this script's parent).
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo "==> [1/4] Terraform init"
cd "$ROOT/terraform"
terraform init                    # download providers, prepare working dir.

echo "==> [2/4] Terraform apply (creates all AWS resources)"
terraform apply -auto-approve     # -auto-approve skips the interactive yes/no.

echo "==> [3/4] Waiting 60s for instances to finish booting (SSH ready)"
sleep 60                          # give cloud-init time so SSH/Ansible works.

echo "==> [4/4] Ansible: configure the web servers"
cd "$ROOT/ansible"
# Best-effort: pull the DB password out of terraform.tfvars so the
# connectivity check can run. For real use, prefer ansible-vault.
DB_PASS="$(grep -E '^\s*db_password' "$ROOT/terraform/terraform.tfvars" 2>/dev/null | head -n1 | cut -d '"' -f2 || true)"
ansible-playbook site.yml -e "db_password=${DB_PASS}"

echo ""
echo "==> Done. Open the app at (allow ~1 min for health checks to pass):"
cd "$ROOT/terraform"
echo -n "    http://"
terraform output -raw alb_dns_name
echo ""
