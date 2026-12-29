"""Compiles the judge (Run.lean) and the model of today (../lean/Model.lean), and plays the one against the other on histories made at random. Lean 4.36.0.

    python3 play.py /path/to/lean/bin                  24,000 histories, under a minute with compiling
    python3 play.py /path/to/lean/bin 50000 3000       the 3,000 histories from number 50,000 on
    python3 play.py /path/to/lean/bin mistakes         the same with one mistake planted at a time, to see that this is noticed (mistakes.py says which)

Nothing is written outside a folder that is removed afterwards. `Compare.lean` says what is compared, and what the changes mean that it names.
"""
import os, re, subprocess, sys, tempfile
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

here = Path(__file__).resolve().parent; whole = here.parent; old = whole.parent / 'lean'
OLD, NEW, AT_ONCE = ['Words', 'Meaning', 'Model'], ['Words', 'Behind', 'Counts', 'Ranks'], 3


def run(cmd, env, **more):
    return subprocess.run([str(c) for c in cmd], text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, env=env, timeout=300, **more)
def must(cmd, env):
    r = run(cmd, env)
    if r.returncode: sys.exit(r.stdout[:6000])
def compiled(tools, out, env, name, text):
    (out / f'{name}.lean').write_text(text)
    must([tools / 'lean', '-DautoImplicit=true', '-R', out, '-o', out / f'{name}.olean', '-c', out / f'{name}.c', out / f'{name}.lean'], env)
    must([tools / 'leanc', '-O2', '-c', '-o', out / f'{name}.o', out / f'{name}.c'], env)
def base(tools, out):
    """Everything that a mistake in the judge leaves alone."""
    env = {'LEAN_PATH': str(out), 'PATH': os.environ['PATH'], 'HOME': str(out)}
    def those_of_today():
        for n in OLD: compiled(tools, out, env, 'Old' + n, re.sub(r'^import (\w+)$', r'import Old\1', (old / f'{n}.lean').read_text(), flags=re.M))
    def new_ones():
        for n in NEW: compiled(tools, out, env, n, (whole / f'{n}.lean').read_text())
    with ThreadPoolExecutor(2) as pool: [f.result() for f in (pool.submit(those_of_today), pool.submit(new_ones))]
    return env
def program(tools, out, env, settle, judge, into, right=None):
    """The judge, with these texts, and what plays it. Gives the program, or what Lean has against it. With `right`, the folder of the judge as it is, only the judge is compiled anew."""
    into.mkdir(exist_ok=True); env = {**env, 'LEAN_PATH': f'{into}:{out}'}
    texts = {'Settle': settle, 'Run': judge, 'Stories': (here / 'Stories.lean').read_text(), 'Compare': (here / 'Compare.lean').read_text()}
    for n in list(texts)[:2 if right else 4]:
        (into / f'{n}.lean').write_text(texts[n])
        r = run([tools / 'lean', '-R', into, '-o', into / f'{n}.olean', '-c', into / f'{n}.c', into / f'{n}.lean'], env)
        if r.returncode: return None, r.stdout
        must([tools / 'leanc', '-O1', '-c', '-o', into / f'{n}.o', into / f'{n}.c'], env)
    those = [into / 'Settle.o', into / 'Run.o'] + [(right or into) / f'{n}.o' for n in ('Stories', 'Compare')]
    must([tools / 'leanc', '-o', into / 'play'] + [out / f'Old{n}.o' for n in OLD] + [out / f'{n}.o' for n in NEW] + those, env)
    return into / 'play', ''
def play_all(play, env, first, count, each=500):
    with ThreadPoolExecutor(AT_ONCE) as pool: return list(pool.map(lambda a: run([play, a, min(each, first + count - a)], env), range(first, first + count, each)))
def shown(parts):
    """What the parts found, added up."""
    total, apart, lines = Counter(), Counter(), []
    for p in parts:
        for l in p.stdout.splitlines():
            if l.startswith('= '):
                for k, n in re.findall(r'([^;=]+): (\d+)', l[2:]): total[k.strip()] += int(n)
            elif l.startswith('~ '):
                for k, n in re.findall(r'([^;~]+): (\d+)', l[2:]): apart[k.strip()] += int(n)
            else: lines.append(l)
    print('\n'.join(lines[:60]))
    for k, n in total.items(): print(f'{n:8} {k}')
    print('Acts that are judged otherwise than today, by the changes that it takes to explain it:')
    for k, n in apart.most_common(): print(f'{n:8} {k}')
    return max(p.returncode for p in parts)


if __name__ == '__main__':
    if len(sys.argv) not in (2, 3, 4) or len(sys.argv) == 3 and sys.argv[2] != 'mistakes': sys.exit(__doc__)
    tools = Path(sys.argv[1]).resolve()
    with tempfile.TemporaryDirectory() as tmp:
        out = Path(tmp); env = base(tools, out); texts = [(whole / f'{n}.lean').read_text() for n in ('Settle', 'Run')]
        play, wrong = program(tools, out, env, *texts, out / 'right')
        if not play: sys.exit(wrong)
        if sys.argv[2:] == ['mistakes']:
            import mistakes
            sys.exit(mistakes.all_(tools, out, env, texts, program, run))
        first, count = map(int, sys.argv[2:] or (0, 24000))
        stories = run([play, 'stories'], env)
        print(stories.stdout or 'Every story ends as it should.\n', end='')
        sys.exit(shown(play_all(play, env, first, count)) or stories.returncode)
