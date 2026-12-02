"""Reproduce the two native installation-capacity experiments in an isolated checkout."""
import argparse
import hashlib
import json
from pathlib import Path
import shutil
import subprocess

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("destination", type=Path)
parser.add_argument("--limits", choices=["current-limits", "larger-install"], required=True)
args = parser.parse_args()
lab = Path(__file__).resolve().parent
repo = lab.parents[2]
target = args.destination.resolve()
if target.exists() or target.is_relative_to(repo):
    parser.error("use a new disposable directory outside the checkout")
target.mkdir(parents=True)
for name in ["src", "account-protocol", "account-service", "scripts", "test", "public",
             "private", "vite", "vendor-patches", "wasm"]:
    shutil.copytree(repo / name, target / name)
for name in ["index.html", "local.html", "vite.config.ts", "tsconfig.json", "tsconfig.app.json",
             "tsconfig.node.json", "package.json", "pnpm-lock.yaml", "pnpm-workspace.yaml"]:
    shutil.copyfile(repo / name, target / name)
(target / "node_modules").symlink_to(repo / "node_modules", target_is_directory=True)
hashes = json.loads((lab / (args.limits + ".sha256.json")).read_text())

def check_bytes(key):
    for name, pair in hashes.items():
        if hashlib.sha256((target / name).read_bytes()).hexdigest() != pair[key]:
            raise ValueError(f"{name} has unexpected {key} contents")

check_bytes("before")
subprocess.run(["git", "apply", "--no-index", "--unidiff-zero", str(lab / (args.limits + ".patch"))],
               cwd=target, check=True)
check_bytes("after")
print(target)
