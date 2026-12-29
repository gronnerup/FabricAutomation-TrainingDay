#!/usr/bin/env bash
# Lets a pipeline sign in as your app registration without a secret, by trusting the
# OIDC tokens its platform issues. Run by you, with `az login` as an owner of the app.
#
#   GitHub (one credential per branch or environment you run from):
#     ./scripts/add-federated-credential.sh <app client id> github <owner/repo> [branch]
#
#   Azure DevOps (copy issuer and subject from the service connection you are creating):
#     ./scripts/add-federated-credential.sh <app client id> ado "<issuer>" "<subject>"
#
# Safe to repeat: an existing credential with the same name is left alone.

set -euo pipefail

app="${1:?app (client) id}" platform="${2:?github or ado}"

case "$platform" in
  github)
    repo="${3:?owner/repo}" branch="${4:-main}"
    name="github-${repo//\//-}-${branch//\//-}"
    issuer="https://token.actions.githubusercontent.com"
    subject="repo:${repo}:ref:refs/heads/${branch}"
    ;;
  ado)
    issuer="${3:?issuer, shown on the service connection}"
    subject="${4:?subject identifier, shown on the service connection}"
    name="ado-$(echo "$subject" | tr -c 'a-zA-Z0-9-' '-' | tail -c 100)"
    ;;
  *)
    echo "platform must be github or ado" >&2; exit 2 ;;
esac

if az ad app federated-credential list --id "$app" --query "[?name=='$name'].name" -o tsv | grep -q .; then
  echo "Federated credential '$name' already exists"
  exit 0
fi

az ad app federated-credential create --id "$app" --parameters "$(jq -n \
  --arg name "$name" --arg issuer "$issuer" --arg subject "$subject" \
  '{name: $name, issuer: $issuer, subject: $subject, audiences: ["api://AzureADTokenExchange"]}')" \
  --query "{name: name, subject: subject}" -o table
