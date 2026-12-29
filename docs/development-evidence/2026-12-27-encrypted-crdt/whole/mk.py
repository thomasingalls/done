"""Compiles these files, each as soon as all that it imports is there, and several side by side.
    python3 mk.py /path/to/lean/bin /some/folder [file ...]     into that folder. What has not changed since is not compiled again. Without a file: all that stands here and in ../equal.
What a file needs is read from its first lines, so nothing has to be listed anywhere. WORKERS=4 says how many at once (6 if nothing is said).
The comparison with the managers of today (RanksToday) needs three files of ../lean. Two of these have the names of files here, so they are compiled under the names OldWords, OldMeaning and OldForce."""
import os, re, subprocess, sys, time
from concurrent.futures import FIRST_COMPLETED, ThreadPoolExecutor, wait
from pathlib import Path
H = Path(__file__).resolve().parent; D = H.parent
def text_of(name):
    """The file, and the folder that a complaint names."""
    if name.startswith('Old') and (D / 'lean' / f'{name[3:]}.lean').exists():
        return re.sub(r'^import (Words|Meaning|Force)$', r'import Old\1', (D / 'lean' / f'{name[3:]}.lean').read_text(), flags=re.M), D / 'lean' / f'{name[3:]}.lean'
    for f in [H / f'{name}.lean', D / 'equal' / f'{name}.lean']:
        if f.exists(): return f.read_text(), f
def plan(names):
    """Every file that these need, and what each needs itself."""
    twice = {f.stem for f in H.glob('*.lean')} & {f.stem for f in (D / 'equal').glob('*.lean')}
    if twice: raise SystemExit(f'here and in ../equal: {sorted(twice)}')
    needs, todo = {}, list(names)
    while todo:
        n = todo.pop()
        if n in needs: continue
        found = text_of(n)
        if not found: raise SystemExit(f'there is no {n}.lean')
        needs[n] = [m for m in re.findall(r'^import (\w+)$', found[0], re.M) if text_of(m)]
        todo += needs[n]
    return needs
def every(): return sorted(f.stem for d in [H, D / 'equal'] for f in d.glob('*.lean'))
def make(lean, build, names=None, workers=None, limit=600):
    """Compiles, and gives what went wrong, what was said, and how long each took."""
    lean, build = Path(lean), Path(build).resolve(); build.mkdir(parents=True, exist_ok=True)
    needs = plan(names or every()); wrong, said, took, done, fresh = {}, {}, {}, set(), set()
    # Whatever takes longest with all that waits for it comes first.
    after = {n: [m for m in needs if n in needs[m]] for n in needs}; weight = {}
    def heavy(n):
        if n not in weight: weight[n] = len(text_of(n)[0]) + max([heavy(m) for m in after[n]], default=0)
        return weight[n]
    def one(n):
        text, f = text_of(n); out, src = build / f'{n}.olean', build / f'{n}.lean'
        if out.exists() and src.exists() and src.read_text() == text and not any(m in fresh for m in needs[n]) and all((build / f'{m}.olean').stat().st_mtime <= out.stat().st_mtime for m in needs[n]): return n, 0, '', 0
        out.unlink(missing_ok=True); src.write_text(text); t = time.time()
        r = subprocess.run([str(lean / 'lean'), '-DautoImplicit=false', '-o', str(out), str(src)], env={'LEAN_PATH': str(build)}, cwd=build, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=limit)
        if r.returncode: out.unlink(missing_ok=True)
        fresh.add(n); return n, r.returncode, r.stdout.replace(str(src), f.name), time.time() - t
    with ThreadPoolExecutor(workers or int(os.environ.get('WORKERS', 6))) as pool:
        running, started = set(), set()
        while True:
            for n in sorted((n for n in needs if n not in started and all(m in done for m in needs[n])), key=heavy, reverse=True): started.add(n); running.add(pool.submit(one, n))
            if not running: break
            ended, running = wait(running, return_when=FIRST_COMPLETED)
            for x in ended:
                n, code, out, t = x.result(); took[n] = t
                if out: said[n] = out
                if code: wrong[n] = out or f'{n}: Lean stopped'
                else: done.add(n)
    for n in needs:
        if n not in done and n not in wrong: said[n] = 'not compiled, because something that it needs is not there'
    return wrong, said, took, [n for n in needs if n not in done]
if __name__ == '__main__':
    if len(sys.argv) < 3: sys.exit(__doc__)
    t = time.time(); wrong, said, took, left = make(sys.argv[1], sys.argv[2], sys.argv[3:])
    most = int(os.environ.get('MAX', 3500))
    for n in said:
        if n not in left or n in wrong: print(f'--- {n}\n{said[n][:most]}')
    for n in sorted(took, key=took.get, reverse=True)[:int(os.environ.get('SLOWEST', 0))]: print(f'{n} {took[n]:.0f} s')
    print(f'{sum(1 for x in took.values() if x)} compiled in {time.time() - t:.0f} s.', f'NOT: {" ".join(left)}' if left else 'All right.'); sys.exit(1 if left else 0)
