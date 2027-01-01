"""Build one deployable folder per client: workspace/ + clients/<name>/ -> build/<name>/.

Usage:
    python deploy/build.py sample
    python deploy/build.py --all
"""

import argparse
import json
import re
import shutil
import struct
import sys
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parent.parent
WORKSPACE = ROOT / "workspace"
CLIENTS = ROOT / "clients"
BUILD = ROOT / "build"

REQUIRED_FIELDS = (
    "client_id",
    "display_name",
    "workspace_name",
    "sources_workspace",
    "source_database",
    "release_ring",
)
LOGO_SIZE = (200, 60)
WAREHOUSE = "wh_sales"


class BuildError(Exception):
    pass


def client_names():
    """Every folder under clients/, except templates (names starting with _)."""
    return sorted(
        p.name for p in CLIENTS.iterdir() if p.is_dir() and not p.name.startswith("_")
    )


def load_client(name):
    """Read and validate clients/<name>/. Returns the settings from client.yml."""
    folder = CLIENTS / name
    config_file = folder / "client.yml"
    if not config_file.is_file():
        raise BuildError(f"{name}: clients/{name}/client.yml not found")

    config = yaml.safe_load(config_file.read_text(encoding="utf-8")) or {}
    missing = [f for f in REQUIRED_FIELDS if config.get(f) in (None, "")]
    if missing:
        raise BuildError(f"{name}: client.yml is missing {', '.join(missing)}")
    if config["client_id"] != name:
        raise BuildError(
            f"{name}: client_id is '{config['client_id']}' but the folder is '{name}'"
        )
    if not isinstance(config["release_ring"], int):
        raise BuildError(f"{name}: release_ring must be a whole number")

    theme = folder / "branding" / "theme.json"
    logo = folder / "branding" / "logo.png"
    for file in (theme, logo):
        if not file.is_file():
            raise BuildError(f"{name}: {file.relative_to(ROOT).as_posix()} not found")

    # The report refers to the theme by this name; another value breaks validation.
    if json.loads(theme.read_text(encoding="utf-8")).get("name") != "theme.json":
        raise BuildError(f'{name}: theme.json must contain "name": "theme.json"')

    header = logo.read_bytes()[:24]
    if header[:8] != b"\x89PNG\r\n\x1a\n":
        raise BuildError(f"{name}: logo.png is not a PNG file")
    size = struct.unpack(">II", header[16:24])
    if size != LOGO_SIZE:
        raise BuildError(f"{name}: logo.png is {size[0]}x{size[1]}, expected 200x60")

    return config


def dev_values():
    """Read the Dev IDs and endpoints that must change, from the files Fabric saved."""
    job_file = WORKSPACE / "cj_load_stg.CopyJob" / "copyjob-content.json"
    job = json.loads(job_file.read_text(encoding="utf-8"))["properties"]
    source = job["source"]["connectionSettings"]["typeProperties"]
    destination = job["destination"]["connectionSettings"]["typeProperties"]

    model_file = (
        WORKSPACE / "SalesPulse.SemanticModel" / "definition" / "expressions.tmdl"
    )
    match = re.search(
        r'Sql\.Database\("([^"]+)",\s*"([^"]+)"\)',
        model_file.read_text(encoding="utf-8"),
    )
    if not match:
        raise BuildError("expressions.tmdl: no Sql.Database(server, database) found")

    return {
        "source_workspace_id": source["workspaceId"],
        "source_item_id": source["artifactId"],
        "copyjob_endpoint": destination["endPoint"],
        "model_endpoint": match.group(1),
        "model_warehouse_id": match.group(2),
    }


def parameters(config, dev):
    """The parameter.yml content: what fabric-cicd swaps when it deploys."""
    env = config["client_id"]
    sources = f"$workspace.{config['sources_workspace']}"
    endpoint = f"$items.Warehouse.{WAREHOUSE}.$sqlendpoint"

    def rule(find, replace, item_type=None):
        entry = {"find_value": find, "replace_value": {env: replace}}
        if item_type:
            entry["item_type"] = item_type
        return entry

    rules = [
        rule(dev["source_workspace_id"], f"{sources}.$id", "CopyJob"),
        rule(
            dev["source_item_id"],
            f"{sources}.$items.SQLDatabase.{config['source_database']}.$id",
            "CopyJob",
        ),
        rule(dev["copyjob_endpoint"], endpoint),
    ]
    # Fabric writes the same address in capitals in the model, and matching is exact.
    if dev["model_endpoint"] != dev["copyjob_endpoint"]:
        rules.append(rule(dev["model_endpoint"], endpoint))
    rules.append(
        rule(
            dev["model_warehouse_id"],
            f"$items.Warehouse.{WAREHOUSE}.$id",
            "SemanticModel",
        )
    )
    return {"find_replace": rules}


def build(name, dev):
    config = load_client(name)
    target = BUILD / name
    if target.exists():
        shutil.rmtree(target)
    # .pbi folders hold local Power BI cache and settings; never deploy them.
    shutil.copytree(WORKSPACE, target, ignore=shutil.ignore_patterns(".pbi"))

    reports = sorted(target.glob("*.Report"))
    if not reports:
        raise BuildError("no *.Report folders found in workspace/")
    for report in reports:
        resources = report / "StaticResources" / "RegisteredResources"
        for file_name in ("theme.json", "logo.png"):
            if not (resources / file_name).is_file():
                raise BuildError(f"{report.name}: no {file_name} to replace")
            shutil.copyfile(
                CLIENTS / name / "branding" / file_name, resources / file_name
            )

    content = parameters(config, dev)
    (target / "parameter.yml").write_text(
        yaml.safe_dump(content, sort_keys=False), encoding="utf-8"
    )
    print(
        f"{name}: built build/{name} "
        f"({len(reports)} reports branded, {len(content['find_replace'])} rules)"
    )


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("client", nargs="?", help="folder name under clients/")
    group.add_argument("--all", action="store_true", help="build every client")
    args = parser.parse_args()

    available = client_names()
    if args.client and args.client not in available:
        print(f"ERROR: unknown client '{args.client}'. Known: {', '.join(available)}")
        return 1
    names = available if args.all else [args.client]
    if not names:
        print("ERROR: no client folders found in clients/")
        return 1

    try:
        dev = dev_values()
    except (BuildError, OSError, KeyError, ValueError) as error:
        print(f"ERROR: could not read the Dev values: {error!r}")
        return 1

    failures = 0
    for name in names:
        try:
            build(name, dev)
        except (BuildError, OSError, ValueError, yaml.YAMLError) as error:
            print(f"ERROR: {error}")
            failures += 1
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
