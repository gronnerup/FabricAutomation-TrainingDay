#!/usr/bin/env bash
# Deploys the folder workspace/ (lakehouses, variable library, notebooks) to
# <prefix>-<environment> with `fab deploy`, which runs fabric-cicd under the hood.
#
#   PREFIX=pg ./deploy.sh <dev|test|prod>
#
# The workspace must exist: Terraform builds the house, the Fabric CLI moves the
# furniture in. Signs in through scripts/fab-login.sh (your session locally, OIDC in
# pipelines). For the same deployment in plain Python, see deploy.py.

set -euo pipefail

environment="${1:-}"
[[ "$environment" =~ ^(dev|test|prod)$ ]] || { echo "Usage: PREFIX=<prefix> $0 <dev|test|prod>" >&2; exit 2; }
prefix="${PREFIX:?Set PREFIX, for example your initials}"
workspace="${WORKSPACE_NAME:-${prefix}-${environment}}"

here="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=../../../scripts/fab-login.sh
source "$here/../../../scripts/fab-login.sh"
fab_login

echo "Deploying $here/workspace to '$workspace' ($environment)"

# config.yml holds placeholder workspace names; point this environment at the real one.
override="{\"core\":{\"workspace\":{\"${environment}\":\"${workspace}\"}}}"
fab deploy --config "$here/config.yml" --target_env "$environment" -P "config_override=${override}" -f
