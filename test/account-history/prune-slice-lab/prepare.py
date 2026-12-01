"""Install the measured prototype in a new disposable directory; leave checkout files alone."""
import argparse
import hashlib
import json
from pathlib import Path
import shutil
import subprocess

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("destination", type=Path)
parser.add_argument("--client", action="store_true", help="include the pending-only scheduler")
parser.add_argument("--warm-tip", action="store_true", help="reuse verified uploads after committed slices")
args = parser.parse_args()
lab = Path(__file__).resolve().parent
repo = lab.parents[2]
target = args.destination.resolve()
if target.exists() or target.is_relative_to(repo):
    parser.error("use a new disposable directory outside the checkout")
target.mkdir(parents=True)
for name in ["account-service", "account-protocol", "test", "src"]:
    shutil.copytree(repo / name, target / name)
for name in ["node_modules", "wasm", "scripts"]:
    (target / name).symlink_to(repo / name, target_is_directory=True)
shutil.copyfile(repo / "package.json", target / "package.json")
if args.warm_tip:
    fixture = Path("docs/account-crypto/first-authority.json")
    (target / fixture.parent).mkdir(parents=True)
    shutil.copyfile(repo / fixture, target / fixture)
parts = ["service"] + (["warm-tip"] if args.warm_tip else []) + (["client"] if args.client else [])
# Reconstruct the historical experiment from the exact seven source files it overlaid.
# The product has since adopted sliced pruning. The archived input hashes still have to match.
pinned = "56672b3cd61230514a71a3caf373c1010c6e7a2e"
inputs = {name for part in ("service", "client", "warm-tip")
          for name in json.loads((lab / (part + ".sha256.json")).read_text())}
for name in inputs:
    (target / name).write_bytes(subprocess.check_output(
        ["git", "show", f"{pinned}:{name}"], cwd=repo))
for part in parts:
    hashes = json.loads((lab / (part + ".sha256.json")).read_text())

    def check_bytes(key):
        for name, pair in hashes.items():
            if hashlib.sha256((target / name).read_bytes()).hexdigest() != pair[key]:
                raise ValueError(f"{part}: unexpected {key} image for {name}")

    check_bytes("before")
    subprocess.run(["git", "apply", "--no-index", "--unidiff-zero", str(lab / (part + ".patch"))],
                   cwd=target, check=True)
    check_bytes("after")
for name in ["prune-step-lab.mjs", "prune-step-paired-lab.mjs", "measure-upload.mjs"] + (
    ["prune-step-scheduler-lab.mjs"] if args.client else []
) + (["prune-step-tip-lab.mjs"] if args.warm_tip else []):
    (target / "test" / "account-history" / name).write_text(
        f"import './prune-slice-lab/{name}';\n")
print(target)
