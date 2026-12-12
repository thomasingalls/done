"""Run one isolated client/SQLite cold read using phase 736's signed fixture generator."""
from pathlib import Path
import subprocess
import sys
import tempfile

here = Path(__file__).resolve().parent
repo = here.parents[3]
phase = repo / "docs/development-evidence/2026-11-27-post-release-repair/736-prune-contention"
seed = (phase / "measure.mjs").read_text()
boundary = "  for (const warm of image ? [false] : [false, true]) {"
assert seed.count(boundary) == 1
seed = seed.split(boundary)[0]
old = "const f = await setup({ after: (fn) => cleanups.push(fn) });"
assert seed.count(old) == 1
seed = seed.replace(old, """const started = performance.now();
  const clock = () => 1000 + Math.floor(performance.now() - started);
  const t = { after: (fn) => cleanups.push(fn) };
  const f = await setup(t, undefined, { now: clock });""")
# Keep the fixture's original relative imports at the same directory depth.
with tempfile.TemporaryDirectory(dir=here.parent) as temp:
    driver = Path(temp) / "measure.mjs"
    driver.write_text("import { measure } from " + repr((here / "observe.mjs").as_uri()) +
                      ";\n" + seed + """
  await measure({ f, seed, t, clock, pair, count, bytes });
} finally {
  for (const cleanup of cleanups.reverse()) await cleanup();
}
""")
    subprocess.run(["node", str(driver), str(int(sys.argv[1]))], cwd=repo, check=True, timeout=600)
