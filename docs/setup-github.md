# Setting up GitHub Actions

The workflows in `.github/workflows/` read **secrets** for credentials and **variables** for
everything else. Nothing tenant-specific is committed, so a fork runs as soon as you've filled
these in.

## 1. Fork the repository

**Fork** at the top of the repository page. On your fork, open **Actions** and enable workflows.
GitHub disables them on forks until you say so.

## 2. Secrets

*Settings > Secrets and variables > Actions > Secrets > New repository secret*

| Secret | Value |
| --- | --- |
| `AZURE_TENANT_ID` | Tenant ID |
| `AZURE_CLIENT_ID` | Application (client) ID of the service principal |
| `AZURE_CLIENT_SECRET` | The client secret value |
| `AZURE_SUBSCRIPTION_ID` | Subscription for the capacity and the Terraform state |

Or from the terminal, with the [GitHub CLI](https://cli.github.com/):

```bash
gh secret set AZURE_TENANT_ID       --body "<tenant id>"
gh secret set AZURE_CLIENT_ID       --body "<client id>"
gh secret set AZURE_CLIENT_SECRET   # prompts, so the secret stays out of your shell history
gh secret set AZURE_SUBSCRIPTION_ID --body "<subscription id>"
```

## 3. Variables

*Settings > Secrets and variables > Actions > Variables > New repository variable*

| Variable | Example | Used by |
| --- | --- | --- |
| `WORKSHOP_PREFIX` | `pg` | everything: names become `rg-pg`, `fcpg`, `pg-dev`, `pg-test`, `pg-cli` |
| `AZURE_LOCATION` | `northeurope` | ARM, Terraform |
| `CAPACITY_ADMINS` | `you@contoso.com,<spn object id>` | ARM, Terraform: comma separated, a UPN for a user, the **object ID** for the service principal |
| `TFSTATE_RESOURCE_GROUP` | `rg-fabric-tfstate` | Terraform |
| `TFSTATE_STORAGE_ACCOUNT` | `tfstatepg2027` | Terraform |
| `TFSTATE_CONTAINER` | `tfstate` | Terraform (optional, `tfstate` is the default) |

`scripts/bootstrap-azure.sh` prints the three `TFSTATE_*` values when it finishes.

```bash
gh variable set WORKSHOP_PREFIX --body "pg"
gh variable set AZURE_LOCATION  --body "northeurope"
gh variable set CAPACITY_ADMINS --body "you@contoso.com,00000000-0000-0000-0000-000000000000"
gh variable set TFSTATE_RESOURCE_GROUP  --body "rg-fabric-tfstate"
gh variable set TFSTATE_STORAGE_ACCOUNT --body "tfstatepg2027"
```

## 4. Run a workflow

*Actions > pick a workflow > Run workflow.* Every workflow is manual (`workflow_dispatch`) and
asks for its inputs. Leave **prefix** blank to use `WORKSHOP_PREFIX`.

Or from the terminal:

```bash
gh workflow run "Foundations: Terraform" -f action=plan
gh run watch
```

## Going further

* **Environments with approvals.** Put the secrets in a GitHub *environment* instead of the
  repository, add a required reviewer, and add `environment: <name>` to the job. Now nobody
  applies Terraform without a second pair of eyes.
* **No secret at all.** Swap the client secret for
  [OpenID Connect](https://docs.github.com/actions/security-for-github-actions/security-hardening-your-deployments/configuring-openid-connect-in-azure):
  a federated credential on the app registration, `permissions: id-token: write` in the workflow,
  and `ARM_USE_OIDC` / `FABRIC_USE_OIDC` for Terraform.
