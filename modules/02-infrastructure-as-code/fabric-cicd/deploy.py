"""Deploy the medallion folder to a Fabric workspace with the fabric-cicd library.

The pipelines use `fab deploy` (deploy.sh), which runs this same library from the Fabric
CLI. This script shows what that looks like in Python, for when you want to add your own
steps before or after the deployment:

    az login
    python deploy.py --environment dev --prefix pg

The workspace has to exist already. That is the point of the split: Terraform builds the
workspaces (the control plane), fabric-cicd fills them (the data plane).
"""

import argparse
import os
from pathlib import Path

from azure.identity import AzureCliCredential
from fabric_cicd import FabricWorkspace, publish_all_items, unpublish_all_orphan_items

HERE = Path(__file__).resolve().parent

# Lakehouses first: the notebook's parameterisation needs their ids. fabric-cicd orders
# the publish by type itself; the list only says what is in scope.
ITEM_TYPES = ["Lakehouse", "VariableLibrary", "Notebook"]


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--environment", required=True, help="dev, test or prod; also picks the variable library value set")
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
        token_credential=AzureCliCredential(),
    )

    publish_all_items(target)

    if not args.no_cleanup:
        # Items removed from the folder are removed from the workspace, so the workspace
        # mirrors git. Lakehouses are never deleted by default: data outlives a deployment.
        unpublish_all_orphan_items(target)

    print(f"Deployment to '{workspace_name}' complete.")


if __name__ == "__main__":
    main()
