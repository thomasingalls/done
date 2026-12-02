"""Create a disposable phase-737 driver beside phase 736; never modify the source checkout."""
from hashlib import sha256
from pathlib import Path
import shutil
import subprocess
import tempfile

here = Path(__file__).resolve().parent
repo = here.parents[3]
base = here.parent / '736-prune-contention'
lab = Path(tempfile.mkdtemp(prefix='.lab737-', dir=here.parent))
sources = lab / 'account-service'
sources.mkdir()
pins = {
    'delivery.ts': 'a799f8ddf66fe15207a7123d81e75cae1c80ad42fe2240d850d9670398cc2555',
    'historyCheckpoint.ts': 'd2d084f4925a8a548650e8baa53728ef318d2d0b0dc7cdce07786dbf898e3ac4',
    'historyMutationPrefix.ts': '594a2dcf626fb087f60647f15d8dc53ed51a8fc5ede7b3b1f203734a94e4aaba',
    'publisherTips.ts': '04b38c52e79fefba9c4fb41311f9f6b8dca2cc09e5c0292d1f0deca20a0d747e',
}
for name, digest in pins.items():
    path = repo / 'account-service' / name
    assert sha256(path.read_bytes()).hexdigest() == digest, name
    shutil.copyfile(path, sources / name)
with (here / 'proof.patch').open('rb') as patch:
    subprocess.run(['patch', '-s', '-p1'], stdin=patch, cwd=lab, check=True)
driver_pins = {
    'container-arm.mjs': 'c95803c6614c1e0abbd902369a7e50b2362011ec5847433bade4bb5f90f75343',
    'measure.mjs': '95f20acc8f209a8e6b33b0e39ba349d31cc3f46aebe40b5ad257a9af142ebc89',
    'service-arm.mjs': 'd5790d89f393da5a94a247918e58ed7f12858057d467cfcb352f805f02e1e03b',
}
for name, digest in driver_pins.items():
    path = base / name
    assert sha256(path.read_bytes()).hexdigest() == digest, name
    shutil.copyfile(path, lab / name)
with (here / 'driver.patch').open('rb') as patch:
    subprocess.run(['patch', '-s', '-p1'], stdin=patch, cwd=lab, check=True)
print(lab)
