"""Independent order check with Lean on PATH and generated input only."""
from pathlib import Path
import os, subprocess as sp, tempfile

here = Path(__file__).resolve().parent
x = here.parent
repo = x.parents[3]
if 'version 4.36.0,' not in sp.check_output(['lean','--version'],text=True):
    raise SystemExit('Use the same Lean 4.36.0 as the earlier experiments')
with tempfile.TemporaryDirectory() as temp:
    file = Path(temp)/'ranks.json'
    sp.run([repo/'node_modules/.bin/vitest','run','--config',x/'vitest.config.ts',
            '--no-cache','collision.test.ts','-t','950 ·'],cwd=repo,check=True,timeout=60,
           env=dict(os.environ,COLLISION_RANKS=str(file)))
    result = sp.run(['lean','--run',here/'Forest.lean',file],text=True,stdout=sp.PIPE,
                    stderr=sp.STDOUT,timeout=60)
    print(result.stdout)
    result.check_returncode()
    if any(w in result.stdout for w in ['sorryAx','error:', 'warning:']):
        raise SystemExit('Check the Lean transcript')
