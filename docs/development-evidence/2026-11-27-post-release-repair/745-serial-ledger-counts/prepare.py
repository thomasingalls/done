"""Add a per-dispatch row authentication counter to a disposable phase 744 run."""
from argparse import ArgumentParser
from pathlib import Path
import subprocess
import sys

parser = ArgumentParser()
parser.add_argument("source", choices=["release", "candidate"])
args = parser.parse_args()
here = Path(__file__).resolve().parent
repo = here.parents[3]
release = "3983e9baf92295bc794ba3d46a98991a8bec34cc"
driver = Path(subprocess.check_output(
    [sys.executable, here.parent / "744-consecutive-prune-turns/prepare.py"], text=True
).strip())
lab = driver.parent

def replace_once(text, old, new):
    assert text.count(old) == 1, old
    return text.replace(old, new)

module = "account-service/delivery.ts"
source = (subprocess.check_output(["git", "show", release + ":" + module], cwd=repo, text=True)
          if args.source == "release" else (repo / module).read_text())
marker = "const verify = async () => {\n      const issuance ="
(lab / "counted-delivery.ts").write_text(replace_once(source, marker,
    "const verify = async () => {\n      globalThis.__countHistoryRow();\n      const issuance ="))

arm = lab / "service-arm.mjs"
text = "import { AsyncLocalStorage } from 'node:async_hooks';\n" + arm.read_text()
text = replace_once(text, "const reply =", """const scope = new AsyncLocalStorage();
globalThis.__countHistoryRow = () => {
  const stat = scope.getStore();
  if (stat) stat.rows++;
};
const reply =""")
text = replace_once(text, "const result = await authority.exchangeHistoryCheckpoint(core, request);",
                    "const stat = {rows: 0};\n    const result = await scope.run(stat, () => authority.exchangeHistoryCheckpoint(core, request));")
arm.write_text(replace_once(text, "reply({ result, ms,", "reply({ result, ms, rows: stat.rows,"))
client = lab / "client-turns.mjs"
text = replace_once(client.read_text(), "'--entrypoint','node',image", """'--mount','type=bind,src='+fileURLToPath(new URL('./counted-delivery.ts',import.meta.url))+',dst=/app/account-service/delivery.ts,readonly',
    '--entrypoint','node',image""")
text = replace_once(text, "const { result, ms, peakKiB }", "const { result, ms, peakKiB, rows }")
client.write_text(replace_once(text, "turn, action, ms:", "turn, action, rows, ms:"))
print(driver)
