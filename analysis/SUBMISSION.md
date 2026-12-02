# Final submission and artifact retention
Student action required: review original AI evidence and write the report independently. No further technical development is recommended. Verified mathematical code snapshot: 1780c837d28a166a21d5cfa1eae697812d7b07cb. Closure documentation may advance branch HEAD without changing executable or proof source; the strict packaging script requires matching commit markers for the actual checkout. Use latest successful Final technical verification run for that exact HEAD (not a normal Lean build).

## Preserve original three native runs
Download from these GitHub Actions artifact pages (authentication may be necessary), before 2 March 2027 (90-day retention):
- Run 46957088311, artifact 15646857581: https://github.com/edfiisher/MTH3022-Project/actions/runs/46957088311/artifacts/15646857581
- Run 46958272347, artifact 15647651262: https://github.com/edfiisher/MTH3022-Project/actions/runs/46958272347/artifacts/15647651262
- Run 46959143357, artifact 15646403934: https://github.com/edfiisher/MTH3022-Project/actions/runs/46959143357/artifacts/15646403934
All three original archive SHA-256 digests verified 2 December, see ARTIFACT-MANIFEST.tsv. Keep ZIPs outside Git or place in results/history/ for packaging; never overwrite current results/ root with an earlier artifact. GitHub archive downloads may require login. The root of each ZIP contains raw CSVs, proof/verification logs, environment and timing data. Downloading with gh run download extracts files, so the ZIP digest applies to original downloaded ZIP, not extracted directory. A documentation-only closure replay, if run, is an additional reproducibility check; retain its raw archive too and disclose any materially different timing, not as a pre-selected primary experiment.

## One consolidated Codespaces procedure
Use a clean checkout. Do not blindly delete existing results; archive them elsewhere first. Commands are for bash, authenticated gh CLI. If GitHub Actions is pending, check its actual status; use local verification fallback only if necessary.
```bash
git switch coursework-colouring-orders
git pull --ff-only
git status --short
HEAD=$(git rev-parse HEAD)
# Confirm latest full successful run matches the exact checked-out SHA.
RUN=$(gh run list --workflow final-technical.yml --branch coursework-colouring-orders \
  --commit "$HEAD" --status success --limit 1 --json databaseId --jq '.[0].databaseId')
test -n "$RUN" && test "$RUN" != null
gh run view "$RUN" --json headSha,conclusion,url
# Existing results/ must be moved OUT of the repo before download.
if test -d results; then mv results "../results-backup-$(date +%Y%m%d%H%M%S)"; fi
mkdir -p results
gh run download "$RUN" -D results
# gh run download with no -n places each artifact in a named subdirectory.
# Move the single full verification artifact's contents to the root:
python3 - <<'PY'
from pathlib import Path
r=Path('results')
d=list(r.glob('final-technical-results-*'))
if len(d)!=1 or not d[0].is_dir(): raise SystemExit('Expected exactly one full verification artifact')
for p in d[0].iterdir():
    target=r/p.name
    if target.exists(): raise SystemExit('Destination conflict: '+str(target))
    p.rename(target)
d[0].rmdir()
PY
test "$(cat results/final-verified-commit.txt)" = "$HEAD"
test "$(cat results/baseline-verified-commit.txt)" = "$HEAD"
# Preserve all three original sessions under results/history/:
mkdir -p results/history
for id in 46957088311 46958272347 46959143357; do
  gh run download "$id" -D "results/history/$id"
done
mkdir -p ai-evidence/originals
```
If there is no matching successful run, stop rather than reuse old markers. Alternatively run `set -o pipefail; mkdir -p results; bash analysis/verify-final.sh 2>&1 | tee results/full-verification.log` on a clean checkout, retaining the environment and all generated outputs. Only proceed on zero exit. In either case preserve original three sessions as above.

Copy the real relevant conversation records (full prompts and responses, screenshots where relevant, earlier 5 Nov register if available) into ai-evidence/originals/. Copy this final conversation including the closure reply. The committed reconstruction is useful but does not replace original records. Redact only irrelevant/private information and label any redactions. Do not change tracked documents locally after verification; put additions in originals/ as untracked files (packaging includes them). Check evidence folder before packaging.

```bash
python3 analysis/package_submission.py ../submission.zip ai-evidence
python3 - <<'PY'
from zipfile import ZipFile
from pathlib import Path
with ZipFile('../submission.zip') as z:
    assert z.testzip() is None
    names=set(z.namelist())
    required=['ai-evidence/01-Initial-coursework-record.md',
              'ai-evidence/02-Chronological-continuation.md',
              'ai-evidence/03-Original-prompts-and-excerpts.md',
              'ai-evidence/README.md','analysis/LEARNING-GUIDE.md',
              'analysis/CLAIM-EVIDENCE.md','results/environment.txt',
              'results/full-verification.log','results/axioms-baseline.log',
              'results/representation-timings.csv','results/observer-overheads.csv',
              'results/strategy-timings.csv','results/relabellings-lean.csv',
              'results/relabellings-python.csv','results/representations-lean.csv',
              'results/representations-python.csv']
    assert set(required)<=names, set(required)-names
    for id in (46957088311,46958272347,46959143357):
        assert any(n.startswith(f'results/history/{id}/') for n in names), id
    assert any(n.startswith('ai-evidence/originals/') for n in names), 'Add original chat evidence first'
    assert not any(n.startswith(('.git/','.lake/','.packaging-test-evidence/')) for n in names)
    print('ZIP integrity and required paths passed:',len(names),'files')
PY
unzip -l ../submission.zip
```
Review the ZIP contents, check original evidence is genuine and relevant, and inspect the full log/axiom output. The checks are structural, not a substitute for reading the material. Submit the ZIP and independently authored PDF (maximum ten pages excluding references, candidate number subtitle) according to the brief. A GitHub source-only ZIP omits ignored generated files. Do not submit the Actions synthetic package fixture.
