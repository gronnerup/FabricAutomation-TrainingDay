# Lab 1: Foundations

## Goal

Build a Fabric platform from nothing: a capacity in Azure, a dev and a test workspace, and a
medallion architecture inside them. You'll do it from your laptop first, then from a pipeline,
and you'll see why the second run of a tool matters more than the first.

**Time:** about 60 minutes for exercises 1 to 5. Exercise 6 is for when you're ahead, or for
after the day.

**Before you start:** the [prerequisites](../../docs/prerequisites.md) are done, including
`scripts/bootstrap-azure.sh`.

## How to use this lab

Each exercise has two folded blocks:

* **📖 Task**: what to do, with hints
* **💡 Solution**: a working answer

Try first, peek second. Five minutes of being stuck teaches more than the solution does.

Pick a **prefix** now: your initials, lowercase, for example `pg`. Everything you create is named
after it. Sharing a tenant with others? Make it unique: `pg-oslo`.

---

## Exercise 1: Terraform from your laptop

<details>
<summary>📖 <strong>Task</strong></summary>

Use the configuration in [terraform/](terraform/) to create a resource group, an F2 capacity and
two workspaces, `<prefix>-dev` and `<prefix>-test`.

1. Copy `terraform.tfvars.example` to `terraform.tfvars` and fill it in. Use variant A (create
   everything).
2. Sign in so Terraform can reach Azure and Fabric.
3. Run `plan`, read it, then `apply`.

**Questions:**
* How many resources does the plan create? Which of them are Azure, which are Fabric?
* Why does the configuration *look up* the capacity with a `data "fabric_capacity"` block right
  after creating it?

</details>

<details>
<summary>💡 <strong>Solution</strong></summary>

```bash
cd modules/01-foundations/terraform
cp terraform.tfvars.example terraform.tfvars    # edit: prefix, capacity_admins

# Option 1: as the service principal (same as the pipelines)
export AZURE_TENANT_ID=... AZURE_CLIENT_ID=... AZURE_CLIENT_SECRET=... AZURE_SUBSCRIPTION_ID=...
./run.sh plan
./run.sh apply

# Option 2: as yourself. Set fabric_use_cli = true in terraform.tfvars
az login
export ARM_SUBSCRIPTION_ID=$(az account show --query id -o tsv)
./run.sh apply
```

The plan creates 5 resources: `azurerm_resource_group`, `azurerm_fabric_capacity`, a
`time_sleep` and two `fabric_workspace`. Set `workspace_admin_group_id` and you get two role
assignments on top. Azure resources go through `azurerm`, Fabric resources through the `fabric` provider.

The lookup is there because Fabric and Azure have **different ids for the same capacity**.
`azurerm` knows the Azure resource id. A workspace needs the Fabric capacity id, which only the
Fabric API knows. The `time_sleep` gives Fabric a minute to notice the new capacity.

In the portal you now have two workspaces on your capacity, each with a workspace identity.

</details>

---

## Exercise 2: The second run

<details>
<summary>📖 <strong>Task</strong></summary>

1. Run `./run.sh plan` again. What does it want to do?
2. In the Fabric portal, change the **description** of `<prefix>-test`. Run `plan` again.
3. Bring the workspace back in line with the code.

**Question:** what would the Fabric CLI script from exercise 3 do in the same situation?

</details>

<details>
<summary>💡 <strong>Solution</strong></summary>

1. *No changes.* The tenant matches the code, so Terraform does nothing. That is the property
   you want from infrastructure code: you can run it any time, without fear.
2. Terraform reports one change: `description` will be updated back to the value in the code.
   That is **drift detection**. Someone changed the platform outside the code, and the plan
   shows it.
3. `./run.sh apply` restores it.

The Fabric CLI script checks whether a lakehouse *exists*. It never compares settings, so it
wouldn't notice a changed description. Imperative scripts can be idempotent, but they don't
detect drift unless you write that yourself.

</details>

---

## Exercise 3: A medallion with the Fabric CLI

<details>
<summary>📖 <strong>Task</strong></summary>

Use [fabric-cli/create-medallion.sh](fabric-cli/create-medallion.sh) to create a workspace
`<prefix>-cli` with three lakehouses on your capacity. Read the script first: it is short.

Then run it a second time.

**Questions:**
* What happens on the second run?
* The lakehouses are created with `enableSchemas=true`. Where can you see that in the portal?

</details>

<details>
<summary>💡 <strong>Solution</strong></summary>

```bash
fab auth login                     # interactive, or with -u/-p/--tenant as the service principal
PREFIX=pg ./modules/01-foundations/fabric-cli/create-medallion.sh
PREFIX=pg ./modules/01-foundations/fabric-cli/create-medallion.sh   # again
```

The second run prints *already there* for every item and creates nothing, because each step
checks with `fab exists` first. Remove those checks and the second run fails on the first
existing item.

Schema-enabled lakehouses show **Schemas > dbo** under *Tables* in the lakehouse explorer.

</details>

---

## Exercise 4: A medallion with fabric-cicd

<details>
<summary>📖 <strong>Task</strong></summary>

Deploy the folder [fabric-cicd/workspace/](fabric-cicd/workspace/) to `<prefix>-dev`, then to
`<prefix>-test`, with [fabric-cicd/deploy.py](fabric-cicd/deploy.py).

Then, in **each** workspace:
1. Open `vl_medallion`. Which value set is active?
2. Open `nb_smoke_test`. Which lakehouse is attached, and from which workspace?
3. Run `nb_smoke_test`. How many rows does it write?

**Question:** the notebook's metadata in git contains the id `00000000-0000-0000-0000-00000000b001`.
Why does it still work?

</details>

<details>
<summary>💡 <strong>Solution</strong></summary>

```bash
az login     # or export AZURE_TENANT_ID / AZURE_CLIENT_ID / AZURE_CLIENT_SECRET
python modules/01-foundations/fabric-cicd/deploy.py --environment dev  --prefix pg
python modules/01-foundations/fabric-cicd/deploy.py --environment test --prefix pg
```

1. `dev` in the dev workspace, `test` in the test workspace. fabric-cicd activates the value set
   with the same name as `--environment`, if `settings.json` lists it.
2. `lh_bronze` from the *same* workspace.
3. 10 rows in dev, 1000 in test. The number comes from the variable library.

The placeholder id is replaced at deploy time.
[parameter.yml](fabric-cicd/workspace/parameter.yml) tells fabric-cicd to swap it for
`$items.Lakehouse.lh_bronze.$id`, the id of the lakehouse it has just created in the target
workspace. One folder in git, any number of workspaces, no ids committed.

</details>

---

## Exercise 5: Now from a pipeline

<details>
<summary>📖 <strong>Task</strong></summary>

Set up your fork for [GitHub](../../docs/setup-github.md) or
[Azure DevOps](../../docs/setup-azure-devops.md), then run:

1. **Foundations: Terraform** with `action: plan`. You applied from your laptop already, so what
   should the plan say?
2. **Foundations: medallion with fabric-cicd** for `dev`.

**Question:** the plan in step 1 doesn't say *no changes*. Why not?

</details>

<details>
<summary>💡 <strong>Solution</strong></summary>

The pipeline wants to create everything again, and an `apply` would fail because the names
are taken. Your laptop has the state in `terraform.tfstate`. The pipeline uses the remote
state in the storage account, which is empty. **Terraform only knows what is in its state.**

Pick one home for the state. Either destroy from the laptop and apply from the pipeline, or
move your local state to the remote backend:

```bash
cd modules/01-foundations/terraform
printf 'terraform {\n  backend "azurerm" {}\n}\n' > backend_pipeline.tf
terraform init -migrate-state \
  -backend-config="resource_group_name=rg-fabric-tfstate" \
  -backend-config="storage_account_name=<yours>" \
  -backend-config="container_name=tfstate" \
  -backend-config="key=<prefix>-foundations.tfstate" \
  -backend-config="use_azuread_auth=true"
```

After that, the pipeline's plan says *no changes*.

</details>

---

## Exercise 6: Going further

Pick what interests you. There are no solutions here: these are the questions we'd ask on a
real project.

* **The ARM route.** Run **Foundations: ARM capacity** with a new prefix, then **Foundations:
  Terraform** with the same prefix and `capacity mode: existing`. Who owns the capacity now, and
  what does `terraform destroy` remove?
* **Existing resource group.** Create an empty resource group by hand and point Terraform at it
  with `resource group mode: existing`. What happens to it on `destroy`?
* **A third environment.** Add `prod` to `environments` in Terraform and a `prod` value set to
  `vl_medallion`. What else has to change for fabric-cicd to deploy it? (Hint: the pipeline
  input lists `dev` and `test`.)
* **Add an item.** Create a notebook in your dev workspace, export it with
  `fab export <prefix>-dev.Workspace/<name>.Notebook -o modules/01-foundations/fabric-cicd/workspace`,
  and deploy to test. Then delete it from the folder and deploy again. What does
  `unpublish_all_orphan_items` do, and why does it leave lakehouses alone?
* **Git integration in Terraform.** The
  [Microsoft tutorial](https://learn.microsoft.com/fabric/cicd/tutorial-end-to-end-automation)
  connects the dev workspace to Azure DevOps with `fabric_workspace_git`. Add it. Why does the
  tutorial say this only works with Azure DevOps and not GitHub?
* **Lose the secret.** Switch the pipeline to OpenID Connect (GitHub) or workload identity
  federation (Azure DevOps).

---

## Clean up

A capacity costs money every hour it exists. When you're done for the day:

```bash
# Terraform: workspaces, capacity and (if Terraform created it) the resource group
./modules/01-foundations/terraform/run.sh destroy        # or the pipeline with action: destroy

# The Fabric CLI workspace isn't in Terraform's state, so remove it yourself
fab rm <prefix>-cli.Workspace -f

# ARM-created capacities, if you made any
PREFIX=<prefix> ./modules/01-foundations/arm/deploy.sh delete
```

Keeping things for later? **Pause** the capacity instead (Azure portal > your capacity >
Pause). A paused capacity costs nothing, and its workspaces come back when you resume it.
