"""Build one client, publish it to its workspace with fabric-cicd, then load its data.

Usage:
    python deploy/deploy.py sample
    python deploy/deploy.py contoso --skip-load    # publish only

Signs in with your `az login` (GitHub Actions will use the same mechanism).
Needs Python 3.11 or later and: pip install -r deploy/requirements.txt
"""

import argparse
import sys
import time

import build

API = "https://api.fabric.microsoft.com/v1"
SCOPE = "https://api.fabric.microsoft.com/.default"
ITEM_TYPES = ["Warehouse", "CopyJob", "DataPipeline", "SemanticModel", "Report"]
PIPELINE = "pl_load"
# Never publish into these: one is synced with Git, the other holds the clients' data.
PROTECTED_WORKSPACES = {"sp-dev", "sp-sources"}
LOAD_TIMEOUT_MINUTES = 30


class DeployError(Exception):
    pass


def call(credential, method, url):
    import requests

    token = credential.get_token(SCOPE).token
    response = requests.request(
        method, url, headers={"Authorization": f"Bearer {token}"}, timeout=60
    )
    if not response.ok:
        raise DeployError(
            f"{method} {url} -> {response.status_code}: {response.text[:500]}"
        )
    return response


def find(credential, url, name):
    """The id of the entry with this displayName in a paged Fabric list, or None."""
    while url:
        page = call(credential, "GET", url).json()
        for entry in page.get("value", []):
            if entry["displayName"] == name:
                return entry["id"]
        url = page.get("continuationUri")
    return None


def publish(credential, client, workspace_id):
    from fabric_cicd import FabricWorkspace, append_feature_flag, publish_all_items

    # Without this the warehouse is created empty, with no tables or procedures.
    append_feature_flag("enable_warehouse_definition_publish")
    target = FabricWorkspace(
        workspace_id=workspace_id,
        environment=client,
        repository_directory=str(build.BUILD / client),
        item_type_in_scope=ITEM_TYPES,
        token_credential=credential,
    )
    publish_all_items(target)


def load(credential, workspace_id):
    """Start pl_load and wait for it to finish."""
    pipeline_id = find(
        credential,
        f"{API}/workspaces/{workspace_id}/items?type=DataPipeline",
        PIPELINE,
    )
    if not pipeline_id:
        raise DeployError(f"{PIPELINE} not found in the workspace")

    started = call(
        credential,
        "POST",
        f"{API}/workspaces/{workspace_id}/items/{pipeline_id}"
        "/jobs/instances?jobType=Pipeline",
    )
    status_url = started.headers.get("Location")
    if not status_url:
        raise DeployError("the pipeline was started but no status address came back")

    deadline = time.monotonic() + LOAD_TIMEOUT_MINUTES * 60
    while time.monotonic() < deadline:
        time.sleep(20)
        job = call(credential, "GET", status_url).json()
        status = job.get("status")
        print(f"  {PIPELINE}: {status}")
        if status == "Completed":
            return
        if status in ("Failed", "Cancelled", "Deduped"):
            raise DeployError(
                f"{PIPELINE} ended as {status}: {job.get('failureReason')}"
            )
    raise DeployError(f"{PIPELINE} still running after {LOAD_TIMEOUT_MINUTES} minutes")


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("client", help="folder name under clients/")
    parser.add_argument(
        "--skip-load",
        action="store_true",
        help="publish only; use this if the Copy job connection needs setting by hand",
    )
    args = parser.parse_args()

    if sys.version_info < (3, 11):
        print("ERROR: fabric-cicd needs Python 3.11 or later")
        return 1
    if args.client not in build.client_names():
        print(
            f"ERROR: unknown client '{args.client}'. "
            f"Known: {', '.join(build.client_names())}"
        )
        return 1

    try:
        config = build.load_client(args.client)
        workspace_name = config["workspace_name"]
        if workspace_name.lower() in PROTECTED_WORKSPACES:
            raise DeployError(f"refusing to deploy into {workspace_name}")

        build.build(args.client, build.dev_values())

        from azure.identity import AzureCliCredential

        credential = AzureCliCredential()
        workspace_id = find(credential, f"{API}/workspaces", workspace_name)
        if not workspace_id:
            raise DeployError(
                f"workspace '{workspace_name}' not found, or you have no access to it"
            )

        print(f"Publishing to {workspace_name}...")
        publish(credential, args.client, workspace_id)

        if args.skip_load:
            print("Published. Load skipped: run pl_load when the connection is set.")
        else:
            print("Loading data...")
            load(credential, workspace_id)
            print(f"{args.client}: deployed and loaded")
    except (build.BuildError, DeployError) as error:
        print(f"ERROR: {error}")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
