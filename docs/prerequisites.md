# Prerequisites

Do this **before the training day**. None of it is hard, but some of it needs an admin, and an
admin is easier to find on a Tuesday afternoon than during a workshop.

You need four things:

1. [Tools on your laptop](#1-tools-on-your-laptop)
2. [A Fabric tenant where you may change two settings](#2-a-fabric-tenant)
3. [An Azure subscription](#3-an-azure-subscription)
4. [A service principal](#4-a-service-principal)

…and, for the pipeline parts, [a GitHub account or an Azure DevOps organisation](#5-somewhere-to-run-pipelines).

At the end there is a [checklist](#checklist) you can run in five minutes.

> **Use a tenant you are allowed to break.** Your company's production tenant is usually the
> wrong place: you need tenant settings changed, an app registration and a subscription where
> you can create resources. A personal Azure subscription (which comes with its own Entra
> tenant) plus a [Fabric trial](https://learn.microsoft.com/fabric/fundamentals/fabric-trial)
> works well, and you are its admin.

---

## 1. Tools on your laptop

| Tool | Version | Install | Check |
| --- | --- | --- | --- |
| Git | any recent | [git-scm.com](https://git-scm.com/downloads) | `git --version` |
| Visual Studio Code | any recent | [code.visualstudio.com](https://code.visualstudio.com/) | |
| Python | 3.12 (3.10 to 3.13 work) | [python.org](https://www.python.org/downloads/) | `python --version` |
| Azure CLI | 2.60 or newer | [Install the Azure CLI](https://learn.microsoft.com/cli/azure/install-azure-cli) | `az version` |
| Terraform | 1.8 or newer | [Install Terraform](https://developer.hashicorp.com/terraform/install) | `terraform version` |
| Fabric CLI and fabric-cicd | pinned | `pip install -r requirements.txt` from this repo | `fab --version` |

Recommended VS Code extensions: *HashiCorp Terraform*, *Python*, *GitHub Actions* or *Azure
Pipelines*.

Then clone this repository and install the Python packages in a virtual environment:

```bash
git clone https://github.com/gronnerup/FabricAutomation-TrainingDay.git
cd FabricAutomation-TrainingDay
python -m venv .venv
source .venv/bin/activate          # Windows: .venv\Scripts\activate
pip install -r requirements.txt
```

The scripts in the labs are bash. On Windows, run them from **Git Bash** or **WSL**.

---

## 2. A Fabric tenant

A **Fabric administrator** must enable two settings in the
[admin portal](https://app.fabric.microsoft.com/admin-portal/tenantSettings) under
*Developer settings*:

| Setting | Why |
| --- | --- |
| **Service principals can use Fabric APIs** | Without it, nothing in this repo can sign in to Fabric as a service principal. |
| **Service principals can create workspaces, connections, and deployment pipelines** | Terraform and the Fabric CLI create workspaces. |

Enable them for **a security group** that contains your service principal, rather than the whole
organisation. Settings can take up to 15 minutes to apply.

You also need a capacity to put workspaces on. The labs create a Fabric F2 capacity in Azure.
If you cannot create one, a **Fabric trial** capacity works for everything except the parts that
create the capacity itself.

---

## 3. An Azure subscription

| You need | Why | How to check |
| --- | --- | --- |
| **Owner** (or Contributor + User Access Administrator) on the subscription, for the one-time setup | The setup script registers a resource provider and assigns roles to the service principal. | Azure portal: Subscription > Access control (IAM) > View my access |
| **Fabric capacity quota** in your region: at least 2 capacity units for an F2 | New subscriptions often have 0 in some regions. | Azure portal: Quotas > Microsoft Fabric |
| A region close to Oslo | Latency and data residency. The labs default to `northeurope`. | |

**Cost.** An F2 capacity costs about USD 0.36 per hour, pay-as-you-go, from the moment it exists
until you pause or delete it. A whole training day costs a few dollars. Forgetting to delete it
for a month costs about USD 260. Every lab ends with a clean-up step.

The one-time Azure setup is a script. It registers the `Microsoft.Fabric` resource provider,
creates a storage account for Terraform state and gives the service principal its roles. Run it
after you've created the service principal in step 4:

```bash
az login
SPN_OBJECT_ID=<object id from step 4> \
TFSTATE_STORAGE_ACCOUNT=<unique name, e.g. tfstatepg2027> \
./scripts/bootstrap-azure.sh
```

---

## 4. A service principal

One service principal runs everything: Terraform, ARM, the Fabric CLI and fabric-cicd. Locally
you can also use your own login, but pipelines need the service principal.

1. Microsoft Entra ID > **App registrations** > **New registration**. Name it something like
   `sp-fabric-automation`. Leave everything else as the default.
2. **Certificates & secrets** > **New client secret**. Copy the **value** right away. You can't
   see it again.
3. Write down three IDs. They are easy to mix up:

| Value | Where | Used for |
| --- | --- | --- |
| **Tenant ID** | App registration > Overview | sign-in everywhere |
| **Application (client) ID** | App registration > Overview | sign-in everywhere |
| **Object ID** of the service principal | **Enterprise applications** > your app > Overview | capacity admin, Azure role assignments |

> The object ID on the *App registration* page is the application object, not the service
> principal. Capacity admin needs the one from *Enterprise applications*. Getting this wrong
> gives a capacity the service principal can't assign workspaces to.

4. Add the service principal to the **security group** from step 2.

If your organisation doesn't let you create app registrations, ask an Entra administrator for
one, along with the secret and the three IDs.

---

## 5. Somewhere to run pipelines

Pick one, or both:

* **GitHub:** a GitHub account. Fork this repository to it during the lab. See
  [setup-github.md](setup-github.md).
* **Azure DevOps:** an organisation and a project where you can create pipelines, service
  connections and variable groups. See [setup-azure-devops.md](setup-azure-devops.md).

Free tiers of both are enough.

---

## Checklist

Run these from the repository folder. All of them should succeed.

```bash
git --version
python --version
terraform version
az version --query '"azure-cli"'
fab --version

# Azure: right subscription, and Microsoft.Fabric registered
az login
az account show --query "{subscription:name, tenant:tenantId}"
az provider show --namespace Microsoft.Fabric --query registrationState     # "Registered"

# Fabric as the service principal: proves both tenant settings and the secret
fab auth login -u <client-id> -p <client-secret> --tenant <tenant-id>
fab ls
```

If `fab ls` signs in but lists nothing, that is fine: the service principal can't see any
workspaces yet. If it fails to sign in, check the tenant setting, the security group and the
secret, in that order.
