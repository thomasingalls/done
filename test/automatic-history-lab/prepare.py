"""Materialize the automatic-history lab from the archived phase 594 fixture."""
import argparse
import hashlib
from pathlib import Path
import shutil
import subprocess
from tempfile import TemporaryDirectory

HERE = Path(__file__).resolve().parent
REPO = HERE.parents[1]
ARCHIVE = (REPO / 'docs/development-evidence/2026-11-27-post-release-repair'
           / '594-automatic-history-lab-gate-2')
FILES = {
    'harnessA.ts': ('lab-harnessA.ts.txt', 'e4778fd9b6a8abe37b1e26b20d638d961debfafc0cc8262b17b1a9e4b0c4d2d9'),
    'vite.config.ts': ('lab-vite.config.ts.txt', '861514b05e2f303b3f3768715a9a915eda114222b5fd2262ff7c24436fe66a29'),
    'instrument578.ts': ('lab-instrument578.ts.txt', '4d71b30fd545301eaab0b51b3e641cb8fc5189fdae31242050c35bc06dba859b'),
    'instrument588.ts': ('lab-instrument588.ts.txt', '202344036cb98bf0aae802a8c46cb8150aa846662227f92d14723fd2665116e5'),
}


def materialize(output):
    if output.exists():
        raise FileExistsError(f'Lab directory already exists: {output}')
    # Apply in an isolated directory; generating a lab does not touch the repository index.
    with TemporaryDirectory() as staging:
        for name, (archive, expected) in FILES.items():
            data = (ARCHIVE / archive).read_bytes()
            if hashlib.sha256(data).hexdigest() != expected:
                raise ValueError(f"Unexpected phase 594 input: {archive}")
            Path(staging, name).write_bytes(data)
        subprocess.run(['git', 'apply', '--no-index', '--unidiff-zero',
                        str(HERE / 'current-source.diff')], cwd=staging, check=True)
        shutil.copyfile(HERE / 'playwright.config.ts.template', Path(staging, 'playwright.config.ts'))
        shutil.copytree(staging, output)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--output', type=Path, default=REPO / 'scripts/performance/lab594')
    materialize(parser.parse_args().output)
