#!/usr/bin/env bash
# The Fabric half of the platform with nothing but the Fabric CLI: a workspace on an existing
# capacity, with three lakehouses in a Lakehouses folder.
#
#   PREFIX=pg ./medallion.sh create <dev|tst|prd>
#   PREFIX=pg ./medallion.sh remove <dev|tst|prd>
#
# Imperative on purpose. Every step checks before it creates, so a second run changes
# nothing. But it only checks that things *exist*: change a setting in the portal and this
# script won't notice. Compare that with Terraform's plan. And because nothing keeps state,
# removing is a job of its own: no state file knows what this script made.
#
# Pairs with the Bicep route: Bicep builds rg-<prefix>-<env> and fc<prefix><env>, this
# script builds <prefix>-<env> on that capacity.
#
# Inputs (environment variables):
#   PREFIX            required, e.g. "pg"
#   WORKSPACE_NAME    default <prefix>-<environment>
#   CAPACITY_NAME     default fc<prefix without hyphens><environment>
#   LAYERS            default "bronze silver gold"
#   WORKSPACE_ADMINS  optional: "User:<object id>,Group:<object id>" get the Admin role.
#                     Running locally you are admin already; a pipeline identity is not you.
#
# Signs in through scripts/fab-login.sh: your session locally, OIDC in pipelines.

set -euo pipefail

usage() { echo "Usage: PREFIX=<prefix> $0 <create|remove> <dev|tst|prd>" >&2; exit 2; }
[[ $# -eq 2 ]] || usage
action="$1" environment="$2"
[[ "$action" =~ ^(create|remove)$ ]] || usage
[[ "$environment" =~ ^(dev|tst|prd)$ ]] || usage

prefix="${PREFIX:?Set PREFIX, for example your initials}"
workspace="${WORKSPACE_NAME:-${prefix}-${environment}}"
capacity="${CAPACITY_NAME:-fc${prefix//-/}${environment}}"
layers="${LAYERS:-bronze silver gold}"
admins="${WORKSPACE_ADMINS:-}"
ws="/${workspace}.Workspace"
folder="${ws}/Lakehouses.Folder"

here="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=../../../scripts/fab-login.sh
source "$here/../../../scripts/fab-login.sh"
fab_login

exists() { fab exists "$1" | grep -qi true; }

if [[ "$action" == "remove" ]]; then
  echo "== Removing workspace: $workspace"
  if exists "$ws"; then
    fab rm "$ws" -f
  else
    echo "   not there"
  fi
  exit 0
fi

echo "== Workspace: $workspace (capacity $capacity)"
if exists "$ws"; then
  echo "   already there"
else
  fab mkdir "$ws" -P "capacityname=${capacity}"
  fab set "$ws" -q description \
    -i "Fabric Automation training day: ${environment}. Created with the Fabric CLI." -f
fi

for admin in ${admins//,/ }; do
  echo "== Admin: $admin"
  fab acl set "$ws" -I "${admin#*:}" -R Admin -f
done

echo "== Folder: Lakehouses"
if exists "$folder"; then
  echo "   already there"
else
  fab mkdir "$folder"
fi

for layer in $layers; do
  echo "== Lakehouse: Lakehouses/$layer"
  if exists "${folder}/${layer}.Lakehouse"; then
    echo "   already there"
  else
    fab mkdir "${folder}/${layer}.Lakehouse" -P enableSchemas=true
  fi
done

echo
echo "== Result"
fab ls "$ws" -l
fab ls "$folder" -l
