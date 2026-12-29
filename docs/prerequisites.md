# Prerequisites

The labs come in two tracks. The **core track** fits the lab slots and needs nothing more than
Fabric and your own login. The **extended track** adds Azure and pipelines, for when you're
ahead or after the day.

| | Core track | Extended track |
| --- | --- | --- |
| [Tools on your laptop](#tools-on-your-laptop) | ✅ | ✅ |
| [A Fabric capacity and a workspace you may create](#fabric) | ✅ (a trial works) | ✅ |
| [An Azure subscription](#azure-subscription) | | ✅ |
| [An app registration for the pipelines](#app-registration-for-the-pipelines) | | ✅ |
| [GitHub or Azure DevOps](#somewhere-to-run-pipelines) | | ✅ |

Do the core track's part **before the day**. Installing tools on conference wifi is no fun.

> **Use a tenant you're allowed to experiment in.** For the extended track you need tenant
> settings changed, an app registration and a subscription where you can create resources. A
> personal Azure subscription, which comes with its own Entra tenant, plus a
> [Fabric trial](https://learn.microsoft.com/fabric/fundamentals/fabric-trial) works well, and
> you're its admin.

---

## Core track

### Tools on your laptop

| Tool | Version | Install | Check |
| --- | --- | --- | --- |
| Git | any recent | [git-scm.com](https://git-scm.com/downloads) | `git --version` |
| VS Code (or Cursor) | any recent | [code.visualstudio.com](https://code.visualstudio.com/) | |
| Python | 3.12 (3.10 to 3.13 work) | [python.org](https://www.python.org/downloads/) | `python --version` |
| Azure CLI | 2.60 or newer | [Install the Azure CLI](https://learn.microsoft.com/cli/azure/install-azure-cli) | `az version` |
| Terraform | 1.8 or newer | [Install Terraform](https://developer.hashicorp.com/terraform/install) | `terraform version` |
| jq | any | [jqlang.org](https://jqlang.org/download/) | `jq --version` |
| Fabric CLI, fabric-cicd | pinned | `pip install -r requirements.txt` from this repo | `fab --version` |

You need the Azure CLI even without Azure: Terraform's Fabric provider borrows its sign-in.

Clone the repository and install the Python packages in a virtual environment:

```bash
git clone https://github.com/gronnerup/FabricAutomation-TrainingDay.git
cd FabricAutomation-TrainingDay
python -m venv .venv
source .venv/bin/activate          # Windows: .venv\Scripts\activate
pip install -r requirements.txt
```

The scripts are bash. On Windows, run them from **Git Bash** or **WSL**.

### Fabric

* A **Fabric capacity** you can assign workspaces to. A
  [Fabric trial](https://learn.microsoft.com/fabric/fundamentals/fabric-trial) works.
* Permission to **create workspaces** and assign them to that capacity.
* A **Fabric admin role is not required.**

### Checklist

```bash
git --version && python --version && terraform version && az version --query '"azure-cli"' && fab --version

fab auth login                   # sign in as yourself
fab ls .capacities               # your capacity is listed
az login --allow-no-subscriptions
az account get-access-token --resource https://api.fabric.microsoft.com --query expiresOn
```

All of them work? You're ready for the core track.

No capacity on the day? Raise your hand. We'll find you a playground before the first lab.

---

## Extended track

### Azure subscription

| You need | Why | How to check |
| --- | --- | --- |
| **Owner** (or Contributor + User Access Administrator) for the one-time setup | The setup script registers a resource provider and assigns roles. | Azure portal > Subscription > Access control (IAM) > View my access |
| **Fabric capacity quota** in your region: at least 2 capacity units for an F2 | New subscriptions often have 0 in some regions. | Azure portal > Quotas > Microsoft Fabric |
| A region close to Oslo | Latency and data residency. The labs default to `northeurope`. | |

**Cost.** An F2 capacity costs about USD 0.36 an hour, pay as you go, from the moment it exists
until you pause or delete it. A training day costs a few dollars. Forgetting it for a month costs
about USD 260. Every lab ends with a clean-up step.

### App registration for the pipelines

One app registration is the identity every pipeline runs as. It has **no secret**: pipelines
sign in with OpenID Connect, and the app trusts their tokens through *federated credentials*.

1. Microsoft Entra ID > **App registrations** > **New registration**. Name it something like
   `fabric-automation-pipelines`. Leave the rest as default.
2. Write down three values. They are easy to mix up:

   | Value | Where | Used for |
   | --- | --- | --- |
   | **Tenant ID** | App registration > Overview | sign-in |
   | **Application (client) ID** | App registration > Overview | sign-in |
   | **Object ID** of the service principal | **Enterprise applications** > your app > Overview | capacity admin, Azure roles |

   > The object ID on the *App registration* page belongs to the application, not the service
   > principal. Capacity admin needs the one from *Enterprise applications*.

3. A **Fabric administrator** enables these settings in the
   [admin portal](https://app.fabric.microsoft.com/admin-portal/tenantSettings) under
   *Developer settings*, for **a security group** that contains the app:

   | Setting | Why |
   | --- | --- |
   | **Service principals can use Fabric APIs** | Lets the pipeline identity call Fabric at all. |
   | **Service principals can create workspaces, connections, and deployment pipelines** | Terraform and the Fabric CLI create workspaces. |

4. Run the one-time Azure setup. It registers `Microsoft.Fabric`, creates a storage account for
   Terraform state and gives the app its roles:

   ```bash
   az login
   APP_CLIENT_ID=<client id> TFSTATE_STORAGE_ACCOUNT=<unique name, e.g. tfstatepg2027> \
     ./scripts/bootstrap-azure.sh
   ```

5. Add a federated credential for wherever your pipelines run. See
   [setup-github.md](setup-github.md) or [setup-azure-devops.md](setup-azure-devops.md).

If you can't create app registrations, ask an Entra administrator for one, plus the three IDs.

### Somewhere to run pipelines

* **GitHub:** fork this repository. See [setup-github.md](setup-github.md).
* **Azure DevOps:** a project where you can create pipelines, service connections and variable
  groups. See [setup-azure-devops.md](setup-azure-devops.md).

Free tiers of both are enough.
