# Demo: Infrastructure as code

What the presenters show, in order, with slide references from the deck. Everything runs from a
private copy of this repository that differs only in its settings (see
[your-own-copy.md](../../docs/your-own-copy.md)), so you can replay every step with your own
prefix.

## Prepared the evening before

Capacities take minutes to create, and nobody wants to watch a progress bar. Each setup has its
own prefix, so they sit side by side:

| Prefix | Pipeline | Inputs | Shows |
| --- | --- | --- | --- |
| `fabfeb` | IaC: Terraform | `apply`, `dev`, scope `platform` | the whole platform in one plan |
| `fabfeb` | IaC: Terraform | `apply`, `test`, scope `platform` | same code, separate state |
| `fabfeb` | IaC: medallion with fabric-cicd | `dev` | furniture already in dev, ready to promote |
| `fabfeb-rg` | IaC: Terraform | `apply`, `dev`, scope `platform`, resource group **existing** (`rg-fabfeb-rg-dev`, created empty by hand) | "the platform team gave me a resource group" |
| `fabfeb-bicep` | IaC: Bicep capacity | `deploy`, `dev` | Bicep, the Azure-only route |
| `fabfeb-bicep` | IaC: Terraform | `apply`, `dev`, scope `workspaces` | Bicep for Azure, Terraform for Fabric |

Pause every capacity except `fcfabfebdev` and `fcfabfebtest` until the session.

## On stage

**1. Recap: three planes** (slide 25). Azure control plane, Fabric control plane, data plane,
and the API behind each.

**2. Bicep stops at the ARM boundary** (slide 26). Open `bicep/main.bicep`: resource group and
capacity, and nothing for workspaces. Show `rg-fabfeb-bicep-dev` in the Azure portal.

**3. One tool for Azure and Fabric** (slides 29 and 30). Walk through `terraform/platform/main.tf`:
the resource group (new or existing), the capacity, the pause, and the workspace module with
its capacity lookup (gotcha 2). Show `env/dev.tfvars` next to `env/test.tfvars`.

**4. Same code, separate state, no secrets.** Run **IaC: Terraform** with `plan` for `dev`:
*no changes*. Point at the state key in the log (`fabfeb-dev-platform.tfstate`), and at the
absence of any secret in the repository settings: OIDC.

**5. Drift.** Change the description of `fabfeb-test` in the portal. Run `plan` for `test`. One
change. That's when Terraform earns its state file.

**6. Fabric CLI, one command at a time** (slide 31). In the terminal, `fab ls`, then
`fab ls fabfeb-dev.Workspace`. Then run `fabric-cli/create-medallion.sh` against `fabfeb`:
three lakehouses. Run it again: *already there*, three times.

**7. Moving the furniture in** (slide 31). Show `fabric-cicd/config.yml` and `parameter.yml`.
Run **IaC: medallion with fabric-cicd** for `test`. In `fabfeb-test`, `vl_medallion` has `test`
active and `nb_smoke_test` points at the test `lh_bronze`. Run it: 1000 rows.

**8. Same thing, other platform.** Open the Azure DevOps pipeline for the same step. Same
parameters, same script, different YAML around it.

**9. Three layers, three owners** (slides 32 and 33). Hand over to frameworks.

## After the session

* **IaC: Terraform** `destroy` for each prefix and environment it built, with the same scope and
  resource group mode.
* **IaC: Bicep capacity** `delete` for `fabfeb-bicep`, `dev`.
* `fab rm fabfeb-cli.Workspace -f` for the Fabric CLI workspace, which no state file knows about.
