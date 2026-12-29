# Demo 1: Foundations

What the presenters show, in order. Everything runs from a private copy of this repository
with its own secrets and settings (see [your-own-copy.md](../../docs/your-own-copy.md)), so you
can replay every step with your own prefix.

## Prepared before the session

Capacities take minutes to create, and nobody wants to watch a progress bar. These setups are
built the evening before. Each one has its own prefix, so they sit side by side:

| Prefix | Pipeline | Settings | Shows |
| --- | --- | --- | --- |
| `fabfeb-tf` | Foundations: Terraform, `apply` | create RG, create capacity | the full Terraform route |
| `fabfeb-rg` | Foundations: Terraform, `apply` | **existing** RG `rg-fabfeb-rg` (made empty by hand) | the "platform team gave me an RG" route |
| `fabfeb-arm` | Foundations: ARM capacity, `deploy` | create RG | ARM, the Azure-only route |
| `fabfeb-arm` | Foundations: Terraform, `apply` | **existing** capacity `fcfabfebarm` | ARM for Azure, Terraform for Fabric |
| `fabfeb-tf` | Foundations: medallion with fabric-cicd, `dev` | | content already in dev, ready to promote |

To save capacity costs, pause every capacity but `fcfabfebtf` until the session.

## On stage

**1. The two planes** (slides). Control plane versus data plane, and which tool fits which.

**2. Terraform, read before run.** Walk through `terraform/main.tf`: resource group (new or
existing), capacity, the capacity lookup and why it's needed, workspaces with identities. Run
**Foundations: Terraform** with `action: plan` on `fabfeb-tf`: *no changes*.

**3. Drift.** Change the description of `fabfeb-tf-test` in the portal. Run `plan` again. One
change. That's the moment Terraform earns its state file.

**4. Two routes to a capacity.** Open the Azure portal on `rg-fabfeb-rg` and `rg-fabfeb-arm`.
Same result, different ownership. Show `arm/azuredeploy.json` next to `terraform/main.tf`, and
why the ARM route stops at the capacity.

**5. Fabric CLI, live.** Run `fabric-cli/create-medallion.sh` from the terminal against
`fabfeb-tf`. Three lakehouses appear. Run it again: *already there* three times.

**6. fabric-cicd, live.** Show `fabric-cicd/workspace/` and `parameter.yml`. Run **Foundations:
medallion with fabric-cicd** for `test`. In the test workspace: `vl_medallion` has `test`
active, `nb_smoke_test` points at the test `lh_bronze`. Run it: 1000 rows.

**7. Same thing, other platform.** Open the Azure DevOps pipeline for the same step. Same
parameters, same script, different YAML around it.

**8. Hand over to the lab.**

## After the session

* **Foundations: Terraform** with `action: destroy` for `fabfeb-tf`, `fabfeb-rg` and
  `fabfeb-arm`, with the same resource group and capacity modes as when they were built.
* **Foundations: ARM capacity** with `action: delete` for `fabfeb-arm`.
* `fab rm fabfeb-tf-cli.Workspace -f` for the Fabric CLI workspace, which no state file knows about.
