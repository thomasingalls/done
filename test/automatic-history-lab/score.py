"""Current part-A scorer. Use in place of the archived gateA.py for future runs."""
import argparse
import contextlib
import io
import json
from pathlib import Path
import runpy
import sys
from start_gate import evaluate

parser = argparse.ArgumentParser()
parser.add_argument("trace")
parser.add_argument("--json", type=Path)
args = parser.parse_args()
archive = (Path(__file__).resolve().parents[2] /
           'docs/development-evidence/2026-11-27-post-release-repair/594-automatic-history-lab-gate-2/lab-gateA.py.txt')
sys.argv = [str(archive), args.trace]
with contextlib.redirect_stdout(io.StringIO()):
    original = runpy.run_path(str(archive))
result, trace = original['out'], original['d']
by_device = {role: evaluate(trace['sched'][role], trace['worker'][role]['u'],
                            trace['endedAt'], trace.get('typeMs', 400)) for role in ('A', 'B')}
result['gate1'] = {'devices': by_device, 'pass': all(r['pass'] for r in by_device.values())}
result_json = json.dumps(result, indent=2)
if args.json:
    args.json.write_text(result_json + '\n')
print(result_json)
