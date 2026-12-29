#!/usr/bin/env bash
# A medallion architecture with nothing but the Fabric CLI: one workspace, three lakehouses.
# Imperative on purpose. Every step checks before it creates, so a second run changes nothing.
# Compare that with Terraform (declarative, with state) and fabric-cicd (deploys a folder).
#
# Called by both pipelines, and runnable locally after `fab auth login`.
#
# Inputs (environment variables):
#   PREFIX          required, e.g. "pg"
#   WORKSPACE_NAME  default <prefix>-cli
#   CAPACITY_NAME   default fc<prefix without hyphens>; used when the workspace has to be created
#   LAYERS          default "bronze silver gold"
#
# Credentials (optional locally): AZURE_TENANT_ID, AZURE_CLIENT_ID, AZURE_CLIENT_SECRET

set -euo pipefail

prefix="${PREFIX:?Set PREFIX, for example your initials}"
workspace="${WORKSPACE_NAME:-${prefix}-cli}"
capacity="${CAPACITY_NAME:-fc${prefix//-/}}"
layers="${LAYERS:-bronze silver gold}"

if [[ -n "${AZURE_CLIENT_ID:-}" ]]; then
  # Build agents have no keyring. Let the CLI fall back to an encrypted file instead.
  fab config set encryption_fallback_enabled true > /dev/null
  fab auth login -u "$AZURE_CLIENT_ID" -p "$AZURE_CLIENT_SECRET" --tenant "$AZURE_TENANT_ID"
fi

exists() { fab exists "$1" | grep -qi true; }

echo "== Workspace: $workspace"
if exists "/${workspace}.Workspace"; then
  echo "   already there"
else
  fab mkdir "/${workspace}.Workspace" -P "capacityname=${capacity}"
  fab set "/${workspace}.Workspace" -q description \
    -i "Fabric Automation training day: medallion created with the Fabric CLI." -f
fi

for layer in $layers; do
  lakehouse="lh_${layer}"
  echo "== Lakehouse: $lakehouse"
  if exists "/${workspace}.Workspace/${lakehouse}.Lakehouse"; then
    echo "   already there"
  else
    fab mkdir "/${workspace}.Workspace/${lakehouse}.Lakehouse" -P enableSchemas=true
  fi
done

echo
echo "== Result"
fab ls "/${workspace}.Workspace" -l
