"""Package a checked-out branch plus ignored outputs and explicitly selected AI evidence.
Run AFTER verification. Does not certify correctness. Review contents before submission.
Usage: python3 analysis/package_submission.py ../submission.zip ai-evidence
"""
from pathlib import Path
import subprocess
import sys
import zipfile

root = Path.cwd().resolve()
dest = Path(sys.argv[1]).resolve()
evidence = (root / sys.argv[2]).resolve()
if root not in evidence.parents or not evidence.is_dir():
    raise SystemExit('Provide a reviewed AI evidence directory inside the repository.')
if not any(p.is_file() for p in evidence.rglob('*')):
    raise SystemExit('AI evidence folder is empty.')
tracked = subprocess.check_output(['git','ls-files','-z']).decode().split('\0')
files = {root / s for s in tracked if s}
for folder in [root/'results', evidence]:
    files.update(p for p in folder.rglob('*') if p.is_file())
required = [
    'results/relabellings-lean.csv', 'results/relabellings-python.csv',
    'results/representations-lean.csv', 'results/representations-python.csv',
    'results/environment.txt', 'results/axioms-baseline.log',
    'results/full-verification.log', 'results/baseline-verified-commit.txt',
    'results/final-verified-commit.txt', 'results/representation-timings.csv',
    'results/observer-overheads.csv', 'results/strategy-timings.csv',
    'results/native-paired-timing.svg', 'results/representation-timing-summary.csv',
    'results/observer-overhead-summary.csv',
    'analysis/data/extended.csv', 'analysis/data/sensitivity.csv',
    'analysis/figures/joined-cycle-failure.svg',
    'analysis/data/joined-cycle-replication.csv', 'analysis/data/joined-cycle-replication-blocks.csv',
    'analysis/data/joined-cycle-stream-audit.csv', 'analysis/data/joined-cycle-exact.csv',
]
for name in required:
    if not (root/name).is_file():
        raise SystemExit('Missing required evidence: '+name)
head = subprocess.check_output(['git','rev-parse','HEAD'],text=True).strip()
if any((root/'results'/name).read_text().strip() != head for name in ('baseline-verified-commit.txt','final-verified-commit.txt')):
    raise SystemExit('Verification evidence does not match current commit; rerun final verification.')
if subprocess.run(['git','diff','--quiet']).returncode or subprocess.run(['git','diff','--cached','--quiet']).returncode:
    raise SystemExit('Tracked source modified since checkout; commit and rerun verification.')
# Optional native result files must exist if discussed in the report.
# Never silently follow symlinks or archive build outputs.
for p in files:
    if not p.is_file() or p.is_symlink() or root not in p.resolve().parents:
        raise SystemExit('Missing, symlink or external path: '+str(p))
    if any(part in {'.git','.lake','__pycache__'} for part in p.relative_to(root).parts):
        raise SystemExit('Unexpected archive path: '+str(p))
if dest in files or root in dest.parents:
    raise SystemExit('Choose output ZIP outside tracked/evidence directories.')
with zipfile.ZipFile(dest,'w',compression=zipfile.ZIP_DEFLATED) as z:
    for p in sorted(files):
        z.write(p,p.relative_to(root).as_posix())
with zipfile.ZipFile(dest) as z:
    assert z.testzip() is None
    assert all(name in z.namelist() for name in required)
    print(f'{len(z.namelist())} files; ZIP CRC check passed. Review archive and logs before submission.')
