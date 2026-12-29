#!/usr/bin/env bash
# The Fabric half of the platform with nothing but the Fabric CLI: a workspace on an existing
# capacity, and three lakehouses in it.
#
#   PREFIX=pg ./create-medallion.sh <dev|tst|prd>
#
# Imperative on purpose. Every step checks before it creates, so a second run changes
# nothing. But it only checks that things *exist*: change a setting in the portal and this
# script won't notice. Compare that with Terraform's plan.
#
# Pairs with the Bicep route: Bicep builds rg-<prefix>-<env> and fc<prefix><env>, this
# script builds <prefix>-<env> on that capacity.
#
# Inputs (environment variables):
#   PREFIX          required, e.g. "pg"
#   WORKSPACE_NAME  default <prefix>-<environment>
#   CAPACITY_NAME   default fc<prefix without hyphens><environment>
#   LAYERS          default "bronze silver gold"
#   WORKSPACE_ADMINS  optional: "User:<object id>,Group:<object id>" get the Admin role.
#                     Running locally you are admin already; a pipeline identity is not you.
#
# Signs in through scripts/fab-login.sh: your session locally, OIDC in pipelines.

set -euo pipefail

environment="${1:-}"
[[ "$environment" =~ ^(dev|tst|prd)$ ]] || { echo "Usage: PREFIX=<prefix> $0 <dev|tst|prd>" >&2; exit 2; }
prefix="${PREFIX:?Set PREFIX, for example your initials}"
workspace="${WORKSPACE_NAME:-${prefix}-${environment}}"
capacity="${CAPACITY_NAME:-fc${prefix//-/}${environment}}"
layers="${LAYERS:-bronze silver gold}"

here="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=../../../scripts/fab-login.sh
source "$here/../../../scripts/fab-login.sh"
fab_login

exists() { fab exists "$1" | grep -qi true; }

echo "== Workspace: $workspace (capacity $capacity)"
if exists "/${workspace}.Workspace"; then
  echo "   already there"
else
  fab mkdir "/${workspace}.Workspace" -P "capacityname=${capacity}"
  fab set "/${workspace}.Workspace" -q description \
    -i "Fabric Automation training day: ${environment}. Created with the Fabric CLI." -f
fi

admins="${WORKSPACE_ADMINS:-}"
for admin in ${admins//,/ }; do
  echo "== Admin: $admin"
  fab acl set "/${workspace}.Workspace" -I "${admin#*:}" -R Admin -f
done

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
