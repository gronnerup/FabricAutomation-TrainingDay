# Module 02: Infrastructure as code

*Part 1, Build the Foundation*

Before anyone writes a notebook, something has to exist for it to live in: a capacity, the
workspaces and the lakehouses. This module builds all of it from code, in four ways, so you can
see what each tool is good at and where it stops.

* **Demo:** [demo.md](demo.md)
* **Lab 1 (part 1):** [lab.md](lab.md)

## Three planes

| | Azure control plane | Fabric control plane | Data plane |
| --- | --- | --- | --- |
| **What** | Resource groups, capacity, Key Vault, identities | Workspaces, roles, domains, connections, git connection | Lakehouses, notebooks, variable libraries, pipelines, models, reports |
| **API** | Azure Resource Manager | Fabric REST API | Item definitions, via git |
| **Changes** | Rarely | Per environment | Every sprint |
| **Tools here** | Bicep, Terraform `azurerm` | Terraform `fabric` | Fabric CLI, `fab deploy` (fabric-cicd) |

> **Terraform builds the house, the Fabric CLI moves the furniture in.**

## What is in this folder

```
02-infrastructure-as-code/
├── terraform/
│   ├── platform/      Azure + Fabric in one plan: resource group, capacity, workspace
│   ├── workspaces/    Fabric only: workspace on an existing capacity (no Azure needed)
│   ├── modules/
│   │   └── workspace/ the workspace both roots use
│   └── run.sh         ./run.sh <platform|workspaces> <plan|apply|destroy> <dev|tst|prd>
├── bicep/             Azure only: resource group + capacity (Bicep stops at the ARM boundary)
├── fabric-cli/        workspace + three lakehouses command by command, and capacity pause/resume
└── fabric-cicd/       a folder of Fabric items, deployed with `fab deploy`
    ├── config.yml
    └── workspace/     Lakehouses/ (bronze, silver, gold), Utils/nb_utils, vl_medallion, nb_smoke_test
```

### Same code, separate state

Each Terraform root deploys **one environment per run**. Only two things change between dev,
tst and prd: the variables file and the state file.

```
terraform plan -var-file=env/dev.tfvars     ->  state: <prefix>-dev
terraform plan -var-file=env/tst.tfvars     ->  state: <prefix>-tst
terraform plan -var-file=env/prd.tfvars     ->  state: <prefix>-prd
```

`run.sh` does the bookkeeping: it picks the variables file, and points Terraform at the right
state. That's a local file when you run on your laptop, or one key per prefix, environment and
root in Azure Storage when a pipeline runs it.

### Why two Terraform roots?

`platform/` is the whole story in one plan, as on the slide. But the `azurerm` provider signs in
to Azure as soon as it starts, even when it has nothing to create. Without an Azure subscription
it fails before Fabric gets a word in. `workspaces/` is the Fabric half on its own, for a
capacity that already exists: a trial, one an admin gave you, or one the Bicep route made. Both
use the same `modules/workspace`, so the workspace is defined once.

## Two stacks, one result

The demo builds the same platform twice, dev, tst and prd each time, by opposite routes:

| | **Declarative stack** | **Azure-native + imperative stack** |
| --- | --- | --- |
| Azure: resource group + capacity | Terraform `platform` | Bicep |
| Fabric: workspace | Terraform (same plan) | Fabric CLI |
| Data plane | `fab deploy` (fabric-cicd) | Fabric CLI: three lakehouses |
| Second run | `plan` says *no changes*, and shows drift | *already there*, but a changed setting goes unnoticed |

Both are repeatable. Only one can tell you what changed.

```mermaid
flowchart LR
    subgraph a["Declarative stack"]
        TF["Terraform platform/<br/>RG + capacity + workspace"] --> DEPLOY["fab deploy<br/>lakehouses + variable library + notebooks"]
    end
    subgraph b["Azure-native + imperative stack"]
        BICEP["Bicep<br/>RG + capacity"] --> CLI["Fabric CLI<br/>workspace + lakehouses"]
    end
    TRIAL["Fabric trial or<br/>existing capacity"] --> WS["Terraform workspaces/<br/>workspace"] --> DEPLOY
```

The bottom route is the lab's core track: a trial capacity, Terraform for the workspace, and
`fab deploy` for the content.

## The pipelines

Each pipeline exists for GitHub Actions and Azure DevOps, with the same inputs, and calls the
script in its folder. You can run the script locally and get the same result.

| Pipeline | Script | Inputs | Builds |
| --- | --- | --- | --- |
| **IaC: Terraform** | `terraform/run.sh` | action, environment, scope (platform or workspaces), resource group mode | `rg-<prefix>-<env>`, `fc<prefix><env>`, `<prefix>-<env>` |
| **IaC: Bicep capacity** | `bicep/deploy.sh` | action (what-if, deploy, delete), environment, resource group mode, SKU | `rg-<prefix>-<env>`, `fc<prefix><env>` |
| **IaC: medallion with Fabric CLI** | `fabric-cli/medallion.sh` | action (create, remove), environment, workspace, capacity | `<prefix>-<env>` on `fc<prefix><env>`, with `bronze`, `silver`, `gold` in a `Lakehouses` folder |
| **IaC: medallion with fabric-cicd** | `fabric-cicd/deploy.sh` | environment | the contents of `fabric-cicd/workspace/` in `<prefix>-<env>` |
| **Capacities: pause or resume** | `fabric-cli/capacities.sh` | action (status, pause, resume), prefix | pauses every training day capacity, and does so every evening |

Every pipeline that takes an environment also offers **all**. On GitHub that's a matrix: dev, tst
and prd side by side. On Azure DevOps it's a promotion: dev, then tst, then prd, and prd waits
for an approval on the `fabric-prd` environment. (GitHub can gate environments too, but only in
public repositories or on GitHub Enterprise.)

**No secrets.** Every pipeline signs in with OpenID Connect (workload identity federation). GitHub
or Azure DevOps hands the run a short-lived token, and Entra ID trusts it because the app
registration has a federated credential for it. On your laptop, the scripts use your own
`az login` and `fab auth login`.

## In an enterprise

The workshop keeps things small so it fits in a morning. On a real platform:

* **One identity per environment**, with federated credentials scoped to that environment.
  prd can only be reached from the prd environment, behind an approval.
* **Least privilege.** Contributor on the resource group, not the subscription. Capacity admin
  through a group. Tenant settings scoped to a security group.
* **Plan on the pull request, apply after merge.** Reviewers see the plan, not just the code.
* **The platform team owns the layer below:** subscriptions, the state storage, identities and
  policy, set up once.
* **One secret remains:** the connection Fabric itself uses to reach git. That's an app secret
  for Azure DevOps, a PAT for GitHub. Keep it in Key Vault.

## Where this leads

These scripts are deliberately small. A real platform adds layers per workspace, git
integration, connections, feature-branch workspaces and a release flow. That's what
**[FabricOps](https://github.com/gronnerup/FabricOps)** does, on top of the same Fabric CLI and
fabric-cicd. It comes back in [module 04](../04-ways-of-working/README.md) and
[module 06](../06-deployment/README.md).

## Reference

* [Microsoft Fabric Terraform provider](https://registry.terraform.io/providers/microsoft/fabric/latest/docs), including [OIDC authentication](https://registry.terraform.io/providers/microsoft/fabric/latest/docs/guides/auth_spn_oidc)
* [azurerm_fabric_capacity](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/fabric_capacity)
* [Microsoft.Fabric/capacities (Bicep)](https://learn.microsoft.com/azure/templates/microsoft.fabric/capacities)
* [Fabric CLI](https://microsoft.github.io/fabric-cli/) and [fabric-cicd](https://microsoft.github.io/fabric-cicd/)
* [Tutorial: end-to-end automation in Fabric](https://learn.microsoft.com/fabric/cicd/tutorial-end-to-end-automation)
