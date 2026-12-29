# Module 01: Foundations, infrastructure as code

Before anyone writes a notebook, something has to exist for it to live in: a capacity, the
workspaces and the lakehouses. This module builds all of that from code, in four different ways,
so you can see what each tool is good at and where it stops.

* **Demo:** [demo.md](demo.md)
* **Lab:** [lab.md](lab.md)

## Two planes, two kinds of tools

Splitting a Fabric platform in two makes the tool choice easy:

| | Control plane | Data plane |
| --- | --- | --- |
| **What** | Resource groups, capacities, workspaces, roles, identities, git connections | Lakehouses, notebooks, variable libraries, pipelines, semantic models, reports |
| **Changes** | Rarely. Built once per environment. | Every sprint. Flows through git. |
| **Best fit** | Declarative, with state: **Terraform**, **ARM/Bicep** | Deploys a folder: **fabric-cicd**. Or step by step: **Fabric CLI** |

This is the split from Microsoft's
[end-to-end automation tutorial](https://learn.microsoft.com/fabric/cicd/tutorial-end-to-end-automation):
provision the stable platform once, then let the volatile content flow.

## What is in this folder

```
01-foundations/
├── terraform/      Azure resource group + capacity, Fabric workspaces <prefix>-dev and <prefix>-test
├── arm/            Azure resource group + capacity only (ARM speaks Azure, not Fabric)
├── fabric-cli/     a workspace with three lakehouses, created command by command
└── fabric-cicd/    a folder of Fabric items, deployed into the Terraform workspaces
    └── workspace/      lh_bronze, lh_silver, lh_gold, vl_medallion, nb_utils, nb_smoke_test
```

```mermaid
flowchart LR
    subgraph control["Control plane"]
        ARM["ARM template<br/>RG + capacity"]
        TF["Terraform<br/>RG + capacity + workspaces"]
    end
    subgraph data["Data plane"]
        CLI["Fabric CLI<br/>workspace + lakehouses"]
        CICD["fabric-cicd<br/>lakehouses + variable library + notebooks"]
    end
    ARM -- "capacity_mode: existing" --> TF
    ARM -- "capacity" --> CLI
    TF -- "<prefix>-dev, <prefix>-test" --> CICD
    TF -- "capacity" --> CLI
```

## The pipelines

Each pipeline exists for GitHub Actions and for Azure DevOps, with the same inputs. Each one
calls the script in its folder, which you can also run locally.

| Pipeline | Script | Inputs | Builds |
| --- | --- | --- | --- |
| **Foundations: Terraform** | `terraform/run.sh` | action (plan, apply, destroy), resource group mode (create, existing), capacity mode (create, existing), SKU | `rg-<prefix>`, `fc<prefix>`, `<prefix>-dev`, `<prefix>-test` |
| **Foundations: ARM capacity** | `arm/deploy.sh` | action (what-if, deploy, delete), resource group mode (create, existing), SKU | `rg-<prefix>`, `fc<prefix>` |
| **Foundations: medallion with Fabric CLI** | `fabric-cli/create-medallion.sh` | workspace, capacity | `<prefix>-cli` with `lh_bronze`, `lh_silver`, `lh_gold` |
| **Foundations: medallion with fabric-cicd** | `fabric-cicd/deploy.py` | environment (dev, test) | the contents of `fabric-cicd/workspace/` in `<prefix>-<environment>` |

Names follow from one **prefix** (your initials, for instance), so several people can share a
tenant and pre-built setups can sit next to each other.

## Variants worth knowing

* **New or existing resource group.** In many organisations a platform team hands you an empty
  resource group and no permission to create one. `resource group mode: existing` deploys into it.
* **Capacity from somewhere else.** `capacity mode: existing` skips the Azure part entirely and
  only builds workspaces, on a capacity made by the ARM pipeline, a trial or an admin.
* **Why not workspaces in ARM?** ARM and Bicep manage Azure resources. Workspaces are Fabric
  resources behind the Fabric REST API. Terraform has providers for both sides, which is why it
  can do the whole control plane in one run.

## Where this leads

The scripts here are deliberately small. Real platforms add layers per workspace, git
integration, connections, feature-branch workspaces and a release flow. That is what
**[FabricOps](https://github.com/gronnerup/FabricOps)** does, building on the same Fabric CLI
and fabric-cicd you use here. We get to it later in the day.

## Reference

* [Microsoft Fabric Terraform provider](https://registry.terraform.io/providers/microsoft/fabric/latest/docs)
* [azurerm_fabric_capacity](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/fabric_capacity)
* [Microsoft.Fabric/capacities ARM reference](https://learn.microsoft.com/azure/templates/microsoft.fabric/capacities)
* [Fabric CLI](https://microsoft.github.io/fabric-cli/)
* [fabric-cicd](https://microsoft.github.io/fabric-cicd/)
* [Tutorial: end-to-end automation in Fabric](https://learn.microsoft.com/fabric/cicd/tutorial-end-to-end-automation)
