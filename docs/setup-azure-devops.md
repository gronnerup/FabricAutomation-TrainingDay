# Setting up Azure DevOps

The pipelines in `.azure-pipelines/` take their credentials from a **service connection** and
everything else from a **variable group**. Both are named `fabric-automation`.

## 1. Get the code into Azure DevOps

Either works:

* **Import** this repository: *Repos > Import repository*, with the GitHub URL. You get a copy
  in Azure Repos.
* **Keep the code on GitHub** and point the pipelines at it. When you create a pipeline, pick
  *GitHub* as the source. Azure DevOps asks to install its GitHub app.

## 2. Service connection

*Project settings > Service connections > New service connection > Azure Resource Manager*

| Field | Value |
| --- | --- |
| Identity type | **App registration or managed identity (manual)** |
| Credential | **Secret** |
| Scope level | Subscription |
| Subscription ID / name | your subscription |
| Application (client) ID | the service principal's client ID |
| Client secret | the secret value |
| Tenant ID | your tenant ID |
| Service connection name | **`fabric-automation`** |

Leave *Grant access permission to all pipelines* unchecked. Azure DevOps asks you to permit the
pipeline on its first run, which is a useful moment to read what you're permitting.

**Why a secret, not workload identity federation?** The pipelines hand the service principal to
Terraform, the Fabric CLI and fabric-cicd through `addSpnToEnvironment`. With a secret that is
one setting. Federation works too (see *Going further*), but every tool then needs its own
token-exchange settings, which is a detour on day one.

## 3. Variable group

*Pipelines > Library > + Variable group*, named **`fabric-automation`**:

| Variable | Example |
| --- | --- |
| `WORKSHOP_PREFIX` | `pg` |
| `AZURE_LOCATION` | `northeurope` |
| `CAPACITY_ADMINS` | `you@contoso.com,<spn object id>` |
| `TFSTATE_RESOURCE_GROUP` | `rg-fabric-tfstate` |
| `TFSTATE_STORAGE_ACCOUNT` | `tfstatepg2027` |
| `TFSTATE_CONTAINER` | `tfstate` |

These are the same names as the GitHub variables, so the scripts read them the same way on
both platforms. None of them is secret. The secret lives in the service connection.

## 4. Create the pipelines

For each file in `.azure-pipelines/`:
*Pipelines > New pipeline > (your repo) > Existing Azure Pipelines YAML file > pick the file >
Save* (not Run). Then rename it to match the file:

| File | Suggested name |
| --- | --- |
| `foundations-terraform.yml` | Foundations - Terraform |
| `foundations-arm.yml` | Foundations - ARM capacity |
| `foundations-fabric-cli.yml` | Foundations - medallion with Fabric CLI |
| `foundations-fabric-cicd.yml` | Foundations - medallion with fabric-cicd |

Or all at once with the
[Azure DevOps CLI extension](https://learn.microsoft.com/azure/devops/cli/):

```bash
az extension add --name azure-devops
az devops configure --defaults organization=https://dev.azure.com/<org> project=<project>

for f in terraform arm fabric-cli fabric-cicd; do
  az pipelines create --name "foundations-$f" --yaml-path ".azure-pipelines/foundations-$f.yml" \
    --repository <repo> --repository-type tfsgit --branch main --skip-first-run
done
```

## 5. Run a pipeline

*Pipelines > pick one > Run pipeline.* The runtime parameters appear in the run dialog. Leave
**prefix** blank to use `WORKSHOP_PREFIX`. The first run asks you to **permit** the service
connection and the variable group.

## Going further

* **Approvals.** Add an *Approvals and checks* rule on the service connection. Every pipeline
  that uses it now waits for a reviewer.
* **Workload identity federation.** Create the service connection with *Workload identity
  federation* instead of a secret, and use `ARM_USE_OIDC` / `FABRIC_USE_OIDC` with the
  `idToken` that `addSpnToEnvironment` exposes.
