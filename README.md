# From Chaos to Confidence: Automating Microsoft Fabric at Scale

Labs, demos and sample code for the full-day training by
[Erwin de Kreuk](https://github.com/edkreuk) and [Peer Grønnerup](https://github.com/gronnerup)
at **Fabric February 2027 in Oslo**.

Over the day you build a Microsoft Fabric data platform without clicking through the portal:
the ground it stands on, a medallion architecture, metadata-driven engineering, and a release
flow from dev to production.

> **What we demo is what you run.** Every demo uses the code and pipelines in this repository.
> We run them from a private copy that differs only in its settings, never in its files.

---

## Before the day

Do the core track of the **[prerequisites](docs/prerequisites.md)**: a handful of tools and a
Fabric capacity (a trial works). The extended track, with Azure and pipelines, is optional.

---

## Agenda

| Time | Session | Module |
| --- | --- | --- |
| | **Morning, part 1: Build the Foundation** | |
| 09:00 | Welcome, introduction and why automation matters | [01 Why automate](modules/01-why-automate/README.md) |
| 09:20 | Architecting for scale | slides |
| 09:40 | Infrastructure as code | [02 Infrastructure as code](modules/02-infrastructure-as-code/README.md) |
| 10:00 | Open-source automation frameworks | [03 Frameworks](modules/03-frameworks/README.md) |
| 10:30 | *Coffee* | |
| | **Morning, part 2: Collaborate at Scale** | |
| 11:00 | Architecting for collaboration · Git and automating ways of working | [04 Ways of working](modules/04-ways-of-working/README.md) |
| 11:40 | **Lab 1** | [Infrastructure as code lab](modules/02-infrastructure-as-code/lab.md) |
| 12:00 | *Lunch* | |
| | **Afternoon, part 3: Engineering with Confidence** | |
| 13:00 | Data engineering at scale | [05 Data engineering](modules/05-data-engineering/README.md) |
| 13:40 | **Lab 2** | |
| 14:00 | *Coffee* | |
| | **Afternoon, part 4: Deploy at Scale** | |
| 14:30 | Deployment strategies · Automating enterprise deployment | [06 Deployment](modules/06-deployment/README.md) |
| 15:20 | Automation tips and tricks | [07 Tips and tricks](modules/07-tips-and-tricks/README.md) |
| 15:40 | Wrap-up and key takeaways | |

Each module folder has the same shape:

```
modules/<nn>-<name>/
├── README.md     what the module covers and how the pieces fit together
├── lab.md        the exercises: a core track for the lab slot, an extended track for later
├── demo.md       what we show, in order, so you can replay it
└── <tool>/       the sample code, one folder per tool, runnable on its own
```

---

## How the repository works

```
├── .github/workflows/     GitHub Actions
├── .azure-pipelines/      the same pipelines for Azure DevOps
├── docs/                  prerequisites and pipeline setup
├── modules/               one folder per session
├── scripts/               one-time setup and shared helpers
└── requirements.txt       pinned Python packages (Fabric CLI, fabric-cicd)
```

**Every pipeline exists twice,** for GitHub Actions and for Azure DevOps, with the same name and
the same inputs. Use whichever your organisation uses.

**Pipelines are thin.** They sign in, map their inputs to environment variables, and call a
script in the module folder. The logic lives in that script, once, and you can run it on your
laptop with the same result. When a pipeline fails, run its script locally.

**No secrets.** Pipelines sign in with OpenID Connect (workload identity federation). On your
laptop, the scripts use your own `az login` and `fab auth login`.

* [Setting up GitHub Actions](docs/setup-github.md)
* [Setting up Azure DevOps](docs/setup-azure-devops.md)
* [Running from your own copy](docs/your-own-copy.md): forks, and how we run our demos

---

## Frameworks we use

Separate open-source projects. We use them during the day, but they aren't copied in here:
download them from their own home, where they're maintained.

| | |
| --- | --- |
| **[FMD Framework](https://github.com/edkreuk/FMD_FRAMEWORK)** | Erwin's Fabric Metadata-Driven framework. [Documentation](https://github.com/edkreuk/FMD_FRAMEWORK_DOCUMENTATION). |
| **[FabricOps](https://github.com/gronnerup/FabricOps)** | Peer's infrastructure-as-code and ways-of-working accelerator for Fabric. |

---

## Earlier editions

The previous version of this workshop lives at
[edkreuk/FabricAutomation-Workshop](https://github.com/edkreuk/FabricAutomation-Workshop).

## Disclaimer

The code is for learning. It can create Azure resources that cost money while they exist: a
Fabric F2 capacity bills by the hour until you pause or delete it. Every lab ends with a
clean-up step.

## License

MIT. See [LICENSE](LICENSE).
