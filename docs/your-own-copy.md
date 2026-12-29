# Running from your own copy

The pipelines need settings that belong to you: your identity, your subscription, your
prefix. So everybody, the presenters included, runs the material from a copy of their own.

## The rule that keeps demos and labs in step

**A copy differs in its settings, never in its files.** Everything tenant-specific comes from
pipeline variables (or, locally, from git-ignored files like `terraform.tfvars`).
That is why the demo on stage and the lab on your laptop run identical code. If you find
yourself editing a file to make it work in your tenant, that file has a value in it that should
have been an input. Please open an issue.

## Attendees: fork it

Fork the repository on GitHub, then follow [setup-github.md](setup-github.md) or
[setup-azure-devops.md](setup-azure-devops.md). To pick up changes we make later:
*Sync fork* on your fork's page, or

```bash
git remote add upstream https://github.com/gronnerup/FabricAutomation-TrainingDay.git
git fetch upstream
git merge upstream/main
```

## Presenters: a private mirror

GitHub doesn't let you fork your own public repository into the same account, and a demo copy
should be private anyway. The presenters keep a **private mirror** that tracks this repository
as `upstream`, and push the same history to Azure DevOps to show both platforms.

```
github.com/gronnerup/FabricAutomation-TrainingDay        public, the material
        │  upstream
        ▼
github.com/gronnerup/FabricAutomation-TrainingDay-Demo   private, runs the GitHub demos
        │  second remote
        ▼
dev.azure.com/<org>/<project>/_git/<repo>                runs the Azure DevOps demos
```

**Setting it up (once):**

```bash
# A private, empty repository for the demo copy
gh repo create gronnerup/FabricAutomation-TrainingDay-Demo --private

# Clone the public repository under a demo name and repoint the remotes
git clone https://github.com/gronnerup/FabricAutomation-TrainingDay.git FabricAutomation-TrainingDay-Demo
cd FabricAutomation-TrainingDay-Demo
git remote rename origin upstream
git remote add origin https://github.com/gronnerup/FabricAutomation-TrainingDay-Demo.git
git remote add ado https://dev.azure.com/<org>/<project>/_git/<repo>
git push -u origin main
git push ado main
```

Then configure the private repository's variables and a federated credential for it
([GitHub](setup-github.md)), and the service connection and variable group in the Azure DevOps
project ([Azure DevOps](setup-azure-devops.md)).

**Day to day:** change the material in the public repository, then bring it across:

```bash
git pull upstream main
git push origin main
git push ado main
```

Fixes found while rehearsing go the other way: commit in the demo copy, then cherry-pick into a
branch of the public repository and open a pull request. If the fix was a value, it belongs in
the settings, not in either repository.
