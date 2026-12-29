# Lab 1, part 1: Infrastructure as code

## Goal

Build a workspace from code, prove that running the code again changes nothing, and move a
medallion architecture into it with `fab deploy`. Then do it again for a second environment,
with the same code and a separate state.

## Two tracks

| | **Core track** | **Extended track** |
| --- | --- | --- |
| Time | the 20-minute lab slot | when you're ahead, or after the day |
| You need | a Fabric capacity (a trial works), your own login | an Azure subscription and an app registration |
| You do | Terraform workspaces, drift, `fab deploy` to dev and tst | capacity in Azure with Terraform or Bicep, the Fabric CLI route, pipelines with OIDC |

**Before you start:** the tools from the [prerequisites](../../docs/prerequisites.md) are
installed, you have cloned this repository and run `pip install -r requirements.txt`.

## How to use this lab

Each exercise has two folded blocks:

* **📖 Task**: what to do, with hints
* **💡 Solution**: a working answer

Try first, peek second.

Pick a **prefix** now: your initials, lowercase, for example `pg`. Everything you create is
named after it. Sharing a tenant? Make it unique: `pg-oslo`.

---

# Core track

## Exercise 1: A workspace from code

<details>
<summary>📖 <strong>Task</strong></summary>

Use the Terraform root [terraform/workspaces/](terraform/workspaces/) to create a workspace
`<prefix>-dev` on your capacity.

1. Find your capacity's name as Fabric shows it.
2. Copy `terraform.tfvars.example` to `terraform.tfvars` and fill in `prefix` and
   `capacity_name`.
3. Sign in, then run `plan` and `apply` for `dev` with `run.sh`.

**Questions:**
* `run.sh` passes `-var-file=env/dev.tfvars`. What is in that file, and what is in
  `terraform.tfvars`? Why split them?
* Where did Terraform put the state?

</details>

<details>
<summary>💡 <strong>Solution</strong></summary>

```bash
fab auth login                   # if you haven't already
fab ls .capacities               # your capacity's name, e.g. Trial-20270101T120000Z-AbCdEfGhIj

cd modules/02-infrastructure-as-code/terraform
cp workspaces/terraform.tfvars.example workspaces/terraform.tfvars    # edit prefix and capacity_name

az login --allow-no-subscriptions    # the Fabric provider uses this session
./run.sh workspaces plan dev
./run.sh workspaces apply dev
```

`env/dev.tfvars` holds what differs **per environment** (here, just `environment = "dev"`).
`terraform.tfvars` holds what differs **per person**: your prefix and your capacity. Split them
and the same environment files work for everyone.

The state is in `workspaces/state/<prefix>-dev.tfstate`. One file per environment. Open it:
it's JSON, and it holds the id of every resource Terraform made.

</details>

---

## Exercise 2: The second run

<details>
<summary>📖 <strong>Task</strong></summary>

1. Run `./run.sh workspaces plan dev` again. What does it want to do?
2. In the Fabric portal, change the **description** of `<prefix>-dev`. Run `plan` again.
3. Bring the workspace back in line with the code.

</details>

<details>
<summary>💡 <strong>Solution</strong></summary>

1. *No changes.* The tenant matches the code, so Terraform does nothing. That's the property
   you want: you can run it any time, without fear.
2. One change: `description` goes back to the value in the code. That's **drift detection**.
   Someone changed the platform outside the code, and the plan shows it.
3. `./run.sh workspaces apply dev`.

</details>

---

## Exercise 3: Move the furniture in

<details>
<summary>📖 <strong>Task</strong></summary>

Deploy the folder [fabric-cicd/workspace/](fabric-cicd/workspace/) to `<prefix>-dev` with
[fabric-cicd/deploy.sh](fabric-cicd/deploy.sh). It runs `fab deploy`, which uses fabric-cicd.

Then, in the workspace:
1. Open `vl_medallion`. Which value set is active?
2. Open `nb_smoke_test`. Which lakehouse is attached?
3. Run `nb_smoke_test`. How many rows does it write?

**Question:** the notebook's metadata in git contains the lakehouse id
`00000000-0000-0000-0000-00000000b001`. Why does it still work?

</details>

<details>
<summary>💡 <strong>Solution</strong></summary>

```bash
cd modules/02-infrastructure-as-code
PREFIX=pg ./fabric-cicd/deploy.sh dev
```

1. `dev`. fabric-cicd activates the value set named after the target environment, if
   `settings.json` lists it.
2. `lh_bronze` from the same workspace.
3. 10 rows. The number comes from the variable library.

The placeholder id is swapped at deploy time.
[parameter.yml](fabric-cicd/workspace/parameter.yml) tells fabric-cicd to replace it with
`$items.Lakehouse.lh_bronze.$id`, the id of the lakehouse it has just created in the target
workspace. One folder in git, any number of workspaces, no ids committed.

</details>

---

## Exercise 4: Same code, separate state

<details>
<summary>📖 <strong>Task</strong></summary>

Create `<prefix>-tst` and deploy the medallion into it. You shouldn't need to edit a single
file.

**Questions:**
* How many state files do you have now?
* How many rows does the smoke test write in tst, and why?

</details>

<details>
<summary>💡 <strong>Solution</strong></summary>

```bash
cd modules/02-infrastructure-as-code
./terraform/run.sh workspaces apply tst
PREFIX=pg ./fabric-cicd/deploy.sh tst
```

Two state files: `<prefix>-dev.tfstate` and `<prefix>-tst.tfstate`. Destroying tst can never
touch dev.

1000 rows: the `tst` value set in `vl_medallion` overrides `sample_rows`.

</details>

**That's the core track.** Skip to [Clean up](#clean-up) if you're done, or carry on.

---

# Extended track

These need an Azure subscription and an app registration. See the
[prerequisites](../../docs/prerequisites.md#extended-track).

## Exercise 5: The whole platform in one plan

<details>
<summary>📖 <strong>Task</strong></summary>

Use [terraform/platform/](terraform/platform/) to create a resource group, an F2 capacity and
the workspace for `dev`, all in one plan.

**Question:** why does the workspace module *look up* the capacity with a
`data "fabric_capacity"` block, right after the capacity was created?

</details>

<details>
<summary>💡 <strong>Solution</strong></summary>

Use a new prefix, or destroy the core-track workspaces first. Otherwise the names clash.

```bash
cd modules/02-infrastructure-as-code/terraform
cp platform/terraform.tfvars.example platform/terraform.tfvars   # prefix, capacity_admins
az login
./run.sh platform apply dev
```

Fabric and Azure have **different ids for the same capacity**. `azurerm` knows the Azure
resource id. A workspace needs the Fabric capacity id, which only the Fabric API knows. The
`time_sleep` gives Fabric a minute to notice the new capacity.

</details>

## Exercise 6: The other stack: Bicep and the Fabric CLI

<details>
<summary>📖 <strong>Task</strong></summary>

Build the same platform by the other route: the capacity with [bicep/](bicep/) (`what-if`
first), then the workspace and three lakehouses with
[fabric-cli/create-medallion.sh](fabric-cli/create-medallion.sh). Run the script twice.

**Questions:**
* What makes the second run of the script safe?
* Change the workspace description in the portal and run the script again. What happens?
  What would Terraform's plan have said?

</details>

<details>
<summary>💡 <strong>Solution</strong></summary>

```bash
cd modules/02-infrastructure-as-code
export PREFIX=pg-bicep CAPACITY_ADMINS="you@contoso.com"
./bicep/deploy.sh what-if dev
./bicep/deploy.sh deploy dev            # rg-pg-bicep-dev + fcpgbicepdev

./fabric-cli/create-medallion.sh dev    # pg-bicep-dev + lh_bronze, lh_silver, lh_gold
./fabric-cli/create-medallion.sh dev    # "already there", four times
```

Every step checks with `fab exists` before it creates, so the second run changes nothing. But
it only checks that things *exist*. The changed description goes unnoticed, where Terraform's
plan would have shown it as drift. Imperative scripts can be idempotent, but they don't detect
drift unless you write that yourself.

</details>

## Exercise 7: From a pipeline, without a secret

<details>
<summary>📖 <strong>Task</strong></summary>

Set up your fork for [GitHub](../../docs/setup-github.md) or
[Azure DevOps](../../docs/setup-azure-devops.md). Then run **IaC: Terraform** with
`action: plan` for an environment you already applied from your laptop.

**Questions:**
* Where is the client secret?
* The plan wants to create everything again. Why?

</details>

<details>
<summary>💡 <strong>Solution</strong></summary>

There is none. The pipeline asks GitHub or Azure DevOps for a short-lived OIDC token, and Entra
ID swaps it for an access token because the app registration has a federated credential for
exactly this repository and branch (or service connection).

The plan wants to create everything because the pipeline uses the remote state in your storage
account, which is empty, while your laptop wrote a local file. **Terraform only knows what is in its state.** Pick one home for each
environment's state. Either destroy from the laptop and apply from the pipeline, or migrate:

```bash
cd modules/02-infrastructure-as-code/terraform/platform
printf 'terraform {\n  backend "azurerm" {}\n}\n' > backend_override.tf
terraform init -migrate-state \
  -backend-config="resource_group_name=rg-fabric-tfstate" \
  -backend-config="storage_account_name=<yours>" \
  -backend-config="container_name=tfstate" \
  -backend-config="key=<prefix>-dev-platform.tfstate" \
  -backend-config="use_azuread_auth=true"
```

</details>

## Exercise 8: Going further

No solutions here: these are the questions we'd ask on a real project.

* **Existing resource group.** Create an empty resource group by hand and point `platform` at
  it (`create_resource_group = false`). What happens to it on `destroy`?
* **Production.** Apply `prd` and deploy to it. What would you change in `env/prd.tfvars`, and
  in the `prd` value set of `vl_medallion`, for a real production platform?
* **Add an item.** Create a notebook in `<prefix>-dev`, export it into `fabric-cicd/workspace/`
  with `fab export`, and deploy to tst. Then delete it from the folder and deploy again.
  What does the unpublish step do, and why does it leave lakehouses alone?
* **The library underneath.** [fabric-cicd/deploy.py](fabric-cicd/deploy.py) does the same as
  `fab deploy`, in Python. When would you want that?
* **Git integration in Terraform.** The
  [Microsoft tutorial](https://learn.microsoft.com/fabric/cicd/tutorial-end-to-end-automation)
  connects the dev workspace to Azure DevOps with `fabric_workspace_git`. Add it to the
  workspace module.

---

## Clean up

A capacity costs money every hour it exists. Run this when you're done for the day:

```bash
cd modules/02-infrastructure-as-code
./terraform/run.sh workspaces destroy dev      # and tst, prd: each environment has its own state
./terraform/run.sh platform destroy dev        # extended: workspace, capacity and resource group
fab rm <prefix>-bicep-dev.Workspace -f         # extended: the Fabric CLI workspace is in no state file
./bicep/deploy.sh delete dev                   # extended: with PREFIX=<prefix>-bicep
```

Keeping things for later? **Pause** the capacity instead (Azure portal > your capacity >
Pause). A paused capacity costs nothing, and its workspaces come back when you resume it.
