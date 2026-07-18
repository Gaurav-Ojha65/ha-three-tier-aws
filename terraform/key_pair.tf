# key_pair.tf
# --------------------------------------------------------------------
# WHAT: Uploads your SSH public key to AWS as an EC2 key pair.
# WHY : EC2 instances embed this public key so you can SSH in with your
#       matching PRIVATE key. Uploading via Terraform keeps setup
#       self-contained — no manual clicking in the console.
# --------------------------------------------------------------------

resource "aws_key_pair" "main" {
  key_name = "${var.project_name}-key"

  # file()       reads the file's contents at apply time.
  # pathexpand() turns a leading "~" into your home directory.
  public_key = file(pathexpand(var.public_key_path))

  tags = { Name = "${var.project_name}-key" }
}
