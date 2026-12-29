"""Deploy the medallion folder to a Fabric workspace with fabric-cicd.

Called by both pipelines, and runnable locally:

    python deploy.py --environment dev --prefix pg
    python deploy.py --environment test --workspace "Some other workspace"

Credentials: AZURE_TENANT_ID / AZURE_CLIENT_ID / AZURE_CLIENT_SECRET when set (pipelines),
otherwise your `az login` session (local).

The workspace has to exist already. That is the point of the split: Terraform builds the
workspaces (the control plane), fabric-cicd fills them (the data plane).
"""

import argparse
import os
from pathlib import Path

from azure.identity import AzureCliCredential, ClientSecretCredential
from fabric_cicd import FabricWorkspace, publish_all_items, unpublish_all_orphan_items

HERE = Path(__file__).resolve().parent

# Lakehouses first: the notebook's parameterisation needs their ids. fabric-cicd orders
# the publish by type itself; the list only says what is in scope.
ITEM_TYPES = ["Lakehouse", "VariableLibrary", "Notebook"]


def credential():
    if os.environ.get("AZURE_CLIENT_ID"):
        return ClientSecretCredential(
            tenant_id=os.environ["AZURE_TENANT_ID"],
            client_id=os.environ["AZURE_CLIENT_ID"],
            client_secret=os.environ["AZURE_CLIENT_SECRET"],
        )
    return AzureCliCredential()


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--environment", required=True, help="dev or test; also picks the variable library value set")
    parser.add_argument("--prefix", default=os.environ.get("PREFIX"), help="workspace becomes <prefix>-<environment>")
    parser.add_argument("--workspace", help="target workspace name, overrides --prefix")
    parser.add_argument("--no-cleanup", action="store_true", help="keep items that are no longer in the folder")
    args = parser.parse_args()

    workspace_name = args.workspace or (args.prefix and f"{args.prefix}-{args.environment}")
    if not workspace_name:
        parser.error("give --workspace, --prefix or set PREFIX")

    print(f"Deploying {HERE / 'workspace'} to '{workspace_name}' as environment '{args.environment}'")

    target = FabricWorkspace(
        workspace_name=workspace_name,
        environment=args.environment,
        repository_directory=str(HERE / "workspace"),
        item_type_in_scope=ITEM_TYPES,
        token_credential=credential(),
    )

    publish_all_items(target)

    if not args.no_cleanup:
        # Items removed from the folder are removed from the workspace, so the workspace
        # mirrors git. Lakehouses are never deleted by default: data outlives a deployment.
        unpublish_all_orphan_items(target)

    print(f"Deployment to '{workspace_name}' complete.")


if __name__ == "__main__":
    main()
