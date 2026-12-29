#!/usr/bin/env bash
# Lets a pipeline sign in as your app registration without a secret, by trusting the
# OIDC tokens its platform issues. Run by you, with `az login` as an owner of the app.
#
#   GitHub (one credential per branch you run from):
#     ./scripts/add-federated-credential.sh <app client id> github <owner/repo> [branch]
#
#     GitHub issues the token's subject in one of two forms, depending on the repository:
#       repo:owner/repo:ref:refs/heads/main                    (classic)
#       repo:owner@<owner id>/repo@<repo id>:ref:refs/heads/main (immutable ids)
#     The script trusts both, so it works either way. The ids come from the GitHub API.
#
#   Azure DevOps (copy issuer and subject from the service connection you are creating):
#     ./scripts/add-federated-credential.sh <app client id> ado "<issuer>" "<subject>"
#
# Safe to repeat: an existing credential with the same name is left alone.

set -euo pipefail

app="${1:?app (client) id}" platform="${2:?github or ado}"

add() { # name issuer subject
  if az ad app federated-credential list --id "$app" --query "[?name=='$1'].name" -o tsv | grep -q .; then
    echo "Federated credential '$1' already exists"
    return 0
  fi
  az ad app federated-credential create --id "$app" --parameters "$(jq -n \
    --arg name "$1" --arg issuer "$2" --arg subject "$3" \
    '{name: $name, issuer: $issuer, subject: $subject, audiences: ["api://AzureADTokenExchange"]}')" \
    --query "{name: name, subject: subject}" -o table
}

case "$platform" in
  github)
    repo="${3:?owner/repo}" branch="${4:-main}"
    issuer="https://token.actions.githubusercontent.com"
    name="github-${repo//\//-}-${branch//\//-}"
    add "$name" "$issuer" "repo:${repo}:ref:refs/heads/${branch}"

    # The immutable-id form needs the numeric owner and repository ids.
    if ids="$(curl -fsSL "https://api.github.com/repos/${repo}" 2>/dev/null | jq -r '"\(.owner.id) \(.id)"' 2>/dev/null)" \
      || ids="$(gh api "repos/${repo}" --jq '"\(.owner.id) \(.id)"' 2>/dev/null)"; then
      read -r owner_id repo_id <<< "$ids"
      add "${name}-ids" "$issuer" "repo:${repo%%/*}@${owner_id}/${repo#*/}@${repo_id}:ref:refs/heads/${branch}"
    else
      echo "Could not read the repository ids from GitHub (private repo? sign in with gh)." >&2
      echo "Only the classic subject was added." >&2
    fi
    ;;
  ado)
    issuer="${3:?issuer, shown on the service connection}"
    subject="${4:?subject identifier, shown on the service connection}"
    add "ado-$(printf '%s' "$subject" | tr -c 'a-zA-Z0-9-' '-' | tail -c 100)" "$issuer" "$subject"
    ;;
  *)
    echo "platform must be github or ado" >&2; exit 2 ;;
esac
