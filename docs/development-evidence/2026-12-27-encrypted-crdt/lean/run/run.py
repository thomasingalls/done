"""Compiles the quick library and runs it.

    python3 run.py /path/to/lean/bin                 how long things take, about half a minute
    python3 run.py /path/to/lean/bin compare         the compiled library against the compiled model, on 10,000 histories, about half a minute
    python3 run.py /path/to/lean/bin compare 50000 20000       the same, on the 20,000 histories from number 50,000 on

You need Lean 4.36.0. Nothing is written outside a folder that is removed afterwards. In what `Measure` prints, the number in brackets is what came out,
such as how many letters are on the page. `Compare` names the first question that is answered differently, and the history with its number.
"""
import os, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

here = Path(__file__).resolve().parent
FILES = ['Words', 'Meaning', 'Spec', 'Model', 'Correct', 'Tools', 'Change', 'Table', 'TableRight', 'Quick', 'Page', 'Told']
if len(sys.argv) not in (2, 3, 5) or sys.argv[2:3] not in ([], ['compare']):
    sys.exit(__doc__)
tools = Path(sys.argv[1]).resolve()
program = 'Compare' if sys.argv[2:] else 'Measure'


def run(cmd, env, show=False):
    r = subprocess.run([str(c) for c in cmd], text=True, stdout=None if show else subprocess.PIPE, stderr=subprocess.STDOUT, env=env, timeout=300)
    if r.returncode and not show:
        sys.exit(r.stdout)
    return r.returncode


with tempfile.TemporaryDirectory() as out:
    env = {'LEAN_PATH': out, 'PATH': os.environ['PATH'], 'HOME': out}
    for n in FILES:
        run([tools / 'lean', '-R', here.parent, '-o', f'{out}/{n}.olean', '-c', f'{out}/{n}.c', here.parent / f'{n}.lean'], env)
    run([tools / 'lean', '-c', f'{out}/{program}.c', here / f'{program}.lean'], env)
    with ThreadPoolExecutor(4) as pool:
        list(pool.map(lambda n: run([tools / 'leanc', '-O2', '-c', '-o', f'{out}/{n}.o', f'{out}/{n}.c'], env), FILES + [program]))
    run([tools / 'leanc', '-o', f'{out}/{program}'] + [f'{out}/{n}.o' for n in FILES + [program]], env)
    if program == 'Measure':
        sys.exit(run([f'{out}/{program}'], env, show=True))
    first, count = map(int, sys.argv[3:] or (0, 10000))
    each = max(1, -(-count // 8))
    with ThreadPoolExecutor(8) as pool:  # Eight at a time, each with its own numbers.
        parts = pool.map(lambda a: run([f'{out}/{program}', a, min(each, first + count - a)], env, show=True), range(first, first + count, each))
        sys.exit(max(parts))
