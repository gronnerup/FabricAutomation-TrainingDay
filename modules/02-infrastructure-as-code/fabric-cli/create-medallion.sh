#!/usr/bin/env bash
# A medallion architecture with nothing but the Fabric CLI: one workspace, three lakehouses.
# Imperative on purpose. Every step checks before it creates, so a second run changes nothing.
# Compare that with Terraform (declarative, with state) and fabric-cicd (deploys a folder).
#
# Called by both pipelines, and runnable locally after `fab auth login`.
#
# Inputs (environment variables):
#   PREFIX          required, e.g. "pg"
#   ENVIRONMENT     default dev; picks the capacity fc<prefix><environment>
#   WORKSPACE_NAME  default <prefix>-cli
#   CAPACITY_NAME   default fc<prefix without hyphens><environment>; used when the workspace has to be created
#   LAYERS          default "bronze silver gold"
#
# Signs in through scripts/fab-login.sh: your session locally, OIDC in pipelines.

set -euo pipefail

prefix="${PREFIX:?Set PREFIX, for example your initials}"
workspace="${WORKSPACE_NAME:-${prefix}-cli}"
environment="${ENVIRONMENT:-dev}"
capacity="${CAPACITY_NAME:-fc${prefix//-/}${environment}}"
layers="${LAYERS:-bronze silver gold}"

here="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=../../../scripts/fab-login.sh
source "$here/../../../scripts/fab-login.sh"
fab_login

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
