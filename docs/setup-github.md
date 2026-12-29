# Setting up GitHub Actions

The workflows in `.github/workflows/` sign in with **OpenID Connect**. GitHub gives each run a
short-lived token, and your app registration trusts it through a federated credential. There
are **no secrets** to configure: everything below is a plain repository variable.

You need the app registration from the
[prerequisites](prerequisites.md#app-registration-for-the-pipelines).

## 1. Fork the repository

**Fork** at the top of the repository page. On your fork, open **Actions** and enable workflows.
GitHub disables them on forks until you say so.

## 2. Trust your fork

Add a federated credential to the app registration for your fork's `main` branch:

```bash
az login
./scripts/add-federated-credential.sh <app client id> github <your-github-user>/FabricAutomation-TrainingDay main
```

Or in the portal: *App registrations > your app > Certificates & secrets > Federated credentials >
Add credential*, scenario **GitHub Actions deploying Azure resources**, entity type **Branch**,
branch `main`.

The credential trusts exactly that repository and branch. A workflow on another branch, or in
someone else's fork, gets no access.

## 3. Variables

*Settings > Secrets and variables > Actions > Variables > New repository variable*

| Variable | Example | Used by |
| --- | --- | --- |
| `AZURE_CLIENT_ID` | `00000000-…` | everything: the app registration's client ID |
| `AZURE_TENANT_ID` | `00000000-…` | everything |
| `AZURE_SUBSCRIPTION_ID` | `00000000-…` | Terraform, Bicep |
| `WORKSHOP_PREFIX` | `pg` | everything: names become `rg-pg-dev`, `fcpgdev`, `pg-dev` |
| `AZURE_LOCATION` | `northeurope` | Terraform, Bicep |
| `CAPACITY_ADMINS` | `you@contoso.com,<object id>` | Terraform, Bicep: comma separated, a UPN for a user, the **object ID** for the app |
| `WORKSPACE_ADMINS` | `User:<your object id>` | Terraform, Fabric CLI: who gets Admin on the workspaces, `User:` or `Group:` plus an object ID, comma separated. Without it, only the pipeline identity can open them. |
| `TFSTATE_RESOURCE_GROUP` | `rg-fabric-tfstate` | Terraform |
| `TFSTATE_STORAGE_ACCOUNT` | `tfstatepg2027` | Terraform |
| `TFSTATE_CONTAINER` | `tfstate` | Terraform (optional, `tfstate` is the default) |

None of these is a secret. A client ID without a secret or a trusted token opens nothing.

With the [GitHub CLI](https://cli.github.com/):

```bash
gh variable set AZURE_CLIENT_ID       --body "<client id>"
gh variable set AZURE_TENANT_ID       --body "<tenant id>"
gh variable set AZURE_SUBSCRIPTION_ID --body "<subscription id>"
gh variable set WORKSHOP_PREFIX       --body "pg"
gh variable set AZURE_LOCATION        --body "northeurope"
gh variable set CAPACITY_ADMINS       --body "you@contoso.com,<object id>"
gh variable set WORKSPACE_ADMINS      --body "User:$(az ad signed-in-user show --query id -o tsv)"
gh variable set TFSTATE_RESOURCE_GROUP  --body "rg-fabric-tfstate"
gh variable set TFSTATE_STORAGE_ACCOUNT --body "tfstatepg2027"
```

## 4. Run a workflow

*Actions > pick a workflow > Run workflow.* Every workflow is manual and asks for its inputs.
Leave **prefix** blank to use `WORKSHOP_PREFIX`.

```bash
gh workflow run "IaC: Terraform" -f action=plan -f environment=dev -f scope=platform
gh run watch
```

## How the sign-in works

Each workflow has `permissions: id-token: write`, which lets the job ask GitHub for an OIDC
token. Then:

* **Terraform:** `ARM_USE_OIDC` and `FABRIC_USE_OIDC` tell both providers and the state backend
  to fetch and exchange tokens themselves.
* **Bicep:** `azure/login` signs `az` in with the token.
* **Fabric CLI and `fab deploy`:** `scripts/fab-login.sh` fetches a token and runs
  `fab auth login --federated-token`.

## Going further

* **Environments with approvals.** Create GitHub environments `dev`, `tst` and `prd`, add a
  required reviewer to `prd`, set `environment: ${{ matrix.environment }}` on the job, and
  change the federated credential's entity type to *Environment*. Now the identity only works
  from an approved prd run.
* **One identity per environment.** Give prd its own app registration with only prd's roles.
