# Setting up Azure DevOps

The pipelines in `.azure-pipelines/` sign in through a **service connection with workload
identity federation**. Azure DevOps gives each run a short-lived token, and your app
registration trusts it. There's no secret anywhere. Non-secret settings come from a
**variable group**. Both are named `fabric-automation`.

You need the app registration from the
[prerequisites](prerequisites.md#app-registration-for-the-pipelines).

## 1. Get the code into Azure DevOps

Either works:

* **Import** this repository: *Repos > Import repository*, with the GitHub URL.
* **Keep the code on GitHub** and point the pipelines at it. When you create a pipeline, pick
  *GitHub* as the source.

## 2. Service connection

*Project settings > Service connections > New service connection > Azure Resource Manager*

| Field | Value |
| --- | --- |
| Identity type | **App registration or managed identity (manual)** |
| Credential | **Workload identity federation** |
| Scope level | Subscription |
| Subscription ID / name | your subscription |
| Application (client) ID | the app registration's client ID |
| Tenant ID | your tenant ID |
| Service connection name | **`fabric-automation`** |

Azure DevOps shows an **Issuer** and a **Subject identifier**. Add them to the app registration
as a federated credential, then finish creating the connection:

```bash
az login
./scripts/add-federated-credential.sh <app client id> ado "<issuer>" "<subject identifier>"
```

Or in the portal: *App registrations > your app > Certificates & secrets > Federated credentials >
Add credential*, scenario **Other issuer**.

Then note the connection's **ID**. Open the service connection, and the ID is the `resourceId=`
part of the URL. Terraform needs it to fetch fresh tokens during a run.

Leave *Grant access permission to all pipelines* unchecked. Azure DevOps asks on the first run,
which is a good moment to read what you're allowing.

## 3. Variable group

*Pipelines > Library > + Variable group*, named **`fabric-automation`**:

| Variable | Example |
| --- | --- |
| `AZURE_SERVICE_CONNECTION_ID` | the ID from step 2 |
| `WORKSHOP_PREFIX` | `pg` |
| `AZURE_LOCATION` | `northeurope` |
| `CAPACITY_ADMINS` | `you@contoso.com,<object id>` |
| `WORKSPACE_ADMINS` | `User:<your object id>` (or `Group:<object id>`), comma separated |
| `TFSTATE_RESOURCE_GROUP` | `rg-fabric-tfstate` |
| `TFSTATE_STORAGE_ACCOUNT` | `tfstatepg2027` |
| `TFSTATE_CONTAINER` | `tfstate` |

These match the GitHub variable names, so the scripts read them the same way on both platforms.
None is secret. Client and tenant ID come from the service connection itself.

## 4. Environments and the approval before prd

The environment pipelines run one stage per environment, in order: dev, then tst, then prd.
Each stage deploys to an Azure DevOps *environment*: `fabric-dev`, `fabric-tst` and
`fabric-prd`. They are created on the first run if they don't exist, or ahead of time under
*Pipelines > Environments > New environment* (resource: None).

Then make prd wait for a person: *Pipelines > Environments > fabric-prd > ⋮ > Approvals and
checks > + > Approvals*, and add yourself or a group. Every stage that deploys to prd now pauses
until someone approves it. Read-only runs (`plan`, `what-if`) never wait.

## 5. Create the pipelines

For each file in `.azure-pipelines/`: *Pipelines > New pipeline > (your repo) > Existing Azure
Pipelines YAML file > pick the file > Save* (not Run). Then rename it:

| File | Name |
| --- | --- |
| `iac-terraform.yml` | IaC - Terraform |
| `iac-bicep.yml` | IaC - Bicep capacity |
| `iac-fabric-cli.yml` | IaC - medallion with Fabric CLI |
| `iac-fabric-cicd.yml` | IaC - medallion with fabric-cicd |
| `capacities.yml` | Capacities - pause or resume |

Or all at once with the [Azure DevOps CLI extension](https://learn.microsoft.com/azure/devops/cli/):

```bash
az extension add --name azure-devops
az devops configure --defaults organization=https://dev.azure.com/<org> project=<project>

for f in iac-terraform iac-bicep iac-fabric-cli iac-fabric-cicd capacities; do
  az pipelines create --name "$f" --yaml-path ".azure-pipelines/$f.yml" \
    --repository <repo> --repository-type tfsgit --branch main --skip-first-run
done
```

## 6. Run a pipeline

*Pipelines > pick one > Run pipeline.* The runtime parameters appear in the run dialog. Leave
**prefix** blank to use `WORKSHOP_PREFIX`. The first run asks you to **permit** the service
connection and the variable group.

## How the sign-in works

Every pipeline signs in with an `AzureCLI@2` step on the `fabric-automation` connection.
`addSpnToEnvironment: true` gives the script the app's client ID, the tenant ID and an OIDC
`idToken`. Then:

* **Terraform:** `ARM_USE_OIDC` and `FABRIC_USE_OIDC`, with the service connection ID and
  `System.AccessToken`, let both providers and the state backend fetch fresh tokens.
* **Bicep:** `az` is already signed in.
* **Fabric CLI and `fab deploy`:** `scripts/fab-login.sh` passes the `idToken` to
  `fab auth login --federated-token`.

## Going further

* **More gates.** Add an approval to `fabric-tst` too, a business-hours check, or a required
  template check on the service connection, so only these pipelines can use it.
* **One identity per environment.** A separate app registration, and service connection, for
  prd, with only prd's roles.
