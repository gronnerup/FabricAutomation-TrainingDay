# Demo: Infrastructure as code

What the presenters show, in order, with slide references from the deck. Everything runs from a
private copy of this repository that differs only in its settings (see
[your-own-copy.md](../../docs/your-own-copy.md)), so you can replay every step with your own
prefix.

The demo builds the same platform twice, by opposite routes, for dev, tst and prd:

| | **Declarative stack** `fabfeb-tf` | **Azure-native + imperative stack** `fabfeb-bicep` |
| --- | --- | --- |
| Runs from | GitHub Actions | Azure DevOps |
| Azure: resource group + capacity | Terraform `platform` | Bicep |
| Fabric: workspace | Terraform (same plan) | Fabric CLI |
| Data plane | `fab deploy` (fabric-cicd) | Fabric CLI: three lakehouses |
| Result | `rg-fabfeb-tf-<env>`, `fcfabfebtf<env>`, `fabfeb-tf-<env>` | `rg-fabfeb-bicep-<env>`, `fcfabfebbicep<env>`, `fabfeb-bicep-<env>` |

## Prepared the evening before

Capacities take minutes to create, and nobody wants to watch a progress bar. Four runs build
everything, thanks to **environment: all**:

| # | Where | Pipeline | Inputs |
| --- | --- | --- | --- |
| 1 | GitHub | IaC: Terraform | `apply`, `all`, scope `platform`, prefix `fabfeb-tf` |
| 2 | GitHub | IaC: medallion with fabric-cicd | `all`, prefix `fabfeb-tf` |
| 3 | Azure DevOps | IaC - Bicep capacity | `deploy`, `all`, prefix `fabfeb-bicep` (approve prd) |
| 4 | Azure DevOps | IaC - medallion with Fabric CLI | `create`, `all`, prefix `fabfeb-bicep` (approve prd) |

Then run **Capacities: pause or resume** with `pause`. It pauses all six, and it runs every
evening anyway. On the morning of the session, run it with `resume` and prefix `fabfeb`, which
matches both stacks.

## On stage

**1. Recap: three planes** (slide 25). Azure control plane, Fabric control plane, data plane,
and the API behind each.

**2. The declarative stack: one tool for Azure and Fabric** (slides 29 and 30). Walk through
`terraform/platform/main.tf`: the resource group (new or existing), the capacity, the pause, and
the workspace module with its capacity lookup (gotcha 2). Show `env/dev.tfvars` next to
`env/prd.tfvars`.

**3. Same code, separate state, no secrets.** On GitHub, run **IaC: Terraform** with `plan`,
`all`, prefix `fabfeb-tf`: three jobs, three state keys, *no changes* everywhere. Point at the
repository settings: variables, no secrets. OIDC.

**4. Drift.** Change the description of `fabfeb-tf-tst` in the portal. Run `plan` for `tst`.
One change. That's when Terraform earns its state file.

**5. Moving the furniture in** (slide 31). Show `fabric-cicd/config.yml` and `parameter.yml`.
In `fabfeb-tf-prd`: `vl_medallion` has `prd` active, `nb_smoke_test` points at that workspace's
`bronze`. Run it: 10,000 rows. In dev it was 10.

**6. The other stack: Bicep stops at the ARM boundary** (slide 26). Open `bicep/main.bicep`:
resource group and capacity, and nothing for workspaces. Show the `rg-fabfeb-bicep-*` groups in
the Azure portal.

**7. The Fabric CLI, one command at a time** (slide 31). In the terminal, `fab ls`, then
`fab ls fabfeb-bicep-dev.Workspace`. Run `fabric-cli/medallion.sh create dev` with
`PREFIX=fabfeb-bicep`: *already there*, five times. Now change that workspace's description in
the portal and run it again: still *already there*. Repeatable, but blind to drift.

**8. Same thing, other platform, plus a gate.** Open the Azure DevOps YAML for a step you just
showed on GitHub: same parameters, same script, different YAML around it. Then start **IaC -
medallion with Fabric CLI** with `create`, `all`: dev, then tst, then prd stops and waits for your
approval. Approve it on screen.

**9. Three layers, three owners** (slides 32 and 33). Terraform builds the house, the Fabric CLI
moves the furniture in. Hand over to frameworks.

## After the session

* **Capacities: pause or resume** with `pause`, to stop billing straight away.
* When you're done with the setup for good:
  * **IaC: Terraform** with `destroy`, `all`, prefix `fabfeb-tf`.
  * **IaC - medallion with Fabric CLI** with `remove`, `all`, prefix `fabfeb-bicep`. The Fabric
    CLI workspaces aren't in any state file, so removing them is a job of its own.
  * **IaC - Bicep capacity** with `delete`, `all`, prefix `fabfeb-bicep`.
