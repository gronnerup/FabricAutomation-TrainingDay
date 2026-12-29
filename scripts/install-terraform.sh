#!/usr/bin/env bash
# Installs a pinned Terraform on a Linux build agent. GitHub uses hashicorp/setup-terraform
# instead; Azure DevOps has no built-in task, and marketplace extensions need an org admin.
set -euo pipefail

version="${TERRAFORM_VERSION:-1.14.3}"

if command -v terraform > /dev/null && terraform version | head -1 | grep -q "v${version}$"; then
  echo "Terraform ${version} already installed"
  exit 0
fi

tmp="$(mktemp -d)"
curl -fsSL -o "$tmp/terraform.zip" \
  "https://releases.hashicorp.com/terraform/${version}/terraform_${version}_linux_amd64.zip"
unzip -o -q "$tmp/terraform.zip" -d "$tmp"
sudo install "$tmp/terraform" /usr/local/bin/terraform
terraform version
