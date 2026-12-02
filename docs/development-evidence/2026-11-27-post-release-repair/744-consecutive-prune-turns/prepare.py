"""Materialize only the signed-account seeding portion of the phase 736 fixture."""
from pathlib import Path
from tempfile import mkdtemp
from shutil import copyfile

here = Path(__file__).resolve().parent
lab = Path(mkdtemp(dir=here.parent, prefix=".lab744-"))
seed = (here.parent / "736-prune-contention" / "measure.mjs").read_text()
boundary = "  for (const warm of image ? [false] : [false, true]) {"
assert seed.count(boundary) == 1
prefix = seed.split(boundary)[0]
for name in ["service-arm.mjs", "client-turns.mjs"]:
    copyfile(here / name, lab / name)
(lab / "measure.mjs").write_text(
    "import { runTurns } from './client-turns.mjs';\n"
    + prefix
    + "  await runTurns({ f, seed, records, pair, count, bytes, policy, image, client });\n"
    + "} finally {\n  for (const cleanup of cleanups.reverse()) await cleanup();\n}\n"
)
print(lab / "measure.mjs")
