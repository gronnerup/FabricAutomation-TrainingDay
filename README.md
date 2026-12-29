# Fabric Automation: Training Day

Labs, demos and sample code for the **Fabric Automation** training day by
[Erwin de Kreuk](https://github.com/edkreuk) and [Peer Grønnerup](https://github.com/gronnerup),
first run at **Fabric February 2027 in Oslo**.

Over the day you build a Microsoft Fabric data platform without clicking through the portal.
You start with the ground it stands on and work your way up: infrastructure as code, a
medallion architecture, metadata-driven integration and a release flow from dev to production.

> **What we demo is what you run.** Every demo on stage uses the code and pipelines in this
> repository. The presenters run them from a private copy that differs only in its secrets and
> settings, never in its files. If it works on stage, it works for you.

---

## Before the day

Work through **[the prerequisites](docs/prerequisites.md)** before you arrive. A Fabric tenant,
an Azure subscription and a service principal take ten minutes at home and an hour on
conference wifi.

---

## The day

| # | Module | You will | Lab |
| --- | --- | --- | --- |
| 01 | [Foundations: infrastructure as code](modules/01-foundations/README.md) | Build resource groups, a capacity and workspaces with Terraform or ARM. Then fill them with a medallion architecture, once with the Fabric CLI and once with fabric-cicd. | [Lab 1](modules/01-foundations/lab.md) |
| | *More modules are added as the agenda is finalised.* | | |

Each module folder has the same shape:

```
modules/<nn>-<name>/
├── README.md     what the module covers and how the pieces fit together
├── lab.md        the exercises: task first, solution folded away
├── demo.md       what the presenters show, in order, so you can replay it later
└── <tool>/       the sample code: one folder per tool, runnable on its own
```

---

## How the repository works

```
├── .github/workflows/     GitHub Actions
├── .azure-pipelines/      the same pipelines for Azure DevOps
├── docs/                  prerequisites and pipeline setup
├── modules/               one folder per module of the day
├── scripts/               one-time setup helpers
└── requirements.txt       pinned Python packages (Fabric CLI, fabric-cicd)
```

**Every pipeline exists twice,** once for GitHub Actions and once for Azure DevOps, with the
same name and the same inputs. Use whichever your organisation uses.

**Pipelines are thin.** They sign in, map their inputs to environment variables and call a
script in the module folder. The logic lives in that script, once, and you can run it on your
own laptop with exactly the same result. When a pipeline fails, run its script locally.

Setting up the pipelines:

* [GitHub Actions](docs/setup-github.md)
* [Azure DevOps](docs/setup-azure-devops.md)
* [Running from your own copy](docs/your-own-copy.md): forks, private mirrors and how the presenters run their demos

---

## Frameworks we use

These are separate open-source projects. We use them during the day, but they are not copied
into this repository. Download them from their own home, where they are maintained.

| | |
| --- | --- |
| **[FMD Framework](https://github.com/edkreuk/FMD_FRAMEWORK)** | Erwin's Fabric Metadata-Driven framework: metadata as the control plane for ingestion and processing. [Documentation](https://github.com/edkreuk/FMD_FRAMEWORK_DOCUMENTATION). |
| **[FabricOps](https://github.com/gronnerup/FabricOps)** | Peer's infrastructure-as-code and ways-of-working accelerator: a recipe describes the platform, feature branches get their own workspaces, and fabric-cicd deploys through environments. |

---

## Earlier editions

The previous version of this workshop lives at
[edkreuk/FabricAutomation-Workshop](https://github.com/edkreuk/FabricAutomation-Workshop).

## Disclaimer

The code is for learning. It creates Azure resources that cost money while they exist: a
Fabric F2 capacity bills by the hour until you pause or delete it. Every lab ends with a
clean-up step. Please do it.

## License

MIT. See [LICENSE](LICENSE).
