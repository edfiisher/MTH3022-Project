# Reproduction and archive procedure

## Environment and verification

Run commands from the repository root with Bash on Linux (the supplied Codespace configuration or equivalent). Requirements: Git, Elan with the toolchain pinned in lean-toolchain (Lean 4.33.1), Python 3.10 or later, Node.js 18 or later, lscpu; authenticated GitHub CLI (gh) for artifact retrieval. No additional Lean packages or third-party Python/Node dependencies. Native timings require a quiet environment and compiled executables.

```bash
set -euo pipefail
mkdir -p results
bash analysis/verify-final.sh 2>&1 | tee results/full-verification.log
```

The script builds the library and experiment targets, executes reporting tests and cross-language comparisons, runs independent structural, sensitivity, exact-enumeration and replication checks, regenerates committed CSVs/figures, checks the named axioms, runs native strategy and matched-representation benchmarks, and validates timing outputs. It writes baseline and final commit markers. Run from a clean checkout with an empty results/ (move an existing results/ outside the repository first). A nonzero exit is a failure, not a verification certificate. Runtime samples naturally vary between runs; deterministic analysis/data and analysis/figures must match exactly. The two CI workflows run the same deterministic checks, with full native experiments and a synthetic archive fixture in final-technical.yml.

### Individual commands

| Command | Output / check |
|---|---|
| lake build | Library and example |
| lake exe reportingTests | Reporting tests, temporary datasets |
| lake exe colouringExperiments | results/relabellings-lean.csv, results/representations-lean.csv |
| python3 analysis/reference_experiment.py --compare results/relabellings-lean.csv | Independent reference rows and exact comparison |
| python3 analysis/representation_experiment.py --compare results/representations-lean.csv | Independent representation rows and exact comparison |
| python3 analysis/structural_checks.py | Crown, witness, membership extrema |
| python3 analysis/transport_checks.py | Transport and representation checks |
| python3 analysis/independent_checks.py | Exact probability and tripartite counts |
| node analysis/extended_checks.js | Extended per-execution CSV, summary and representation-spread.svg |
| node analysis/sensitivity.js | Original seed/cell counts and aggregate (unchanged) |
| node analysis/joined_cycle_replication.js | Separate 200,000-trial n=9 check, block counts, stream audit and joined-cycle-failure.svg |
| python3 analysis/joined_cycle_exact.py | Exact weighted deletion enumeration; independent replay of all 20 replication blocks and original n=9 step batches; statistics check |
| node analysis/native_summary.js | Primary native comparison CSV and SVG (from archived summaries) |
| lake build +LeanGraphAssessment.RepresentationTheory; lake env lean analysis/lean-audit/Axioms.lean | Formal theorem audit (pipe to log and run audit_axioms.py) |
| lake exe representationTimings; python3 analysis/timing_analysis.py | Raw paired/overhead timings, validated summaries and SVG |
| lake exe colouringExperiments --timings | Raw phase timings and toolchain |
| lake exe benchmarks --fresh | Supplied native benchmarks with a new active dataset |

### Joined-cycle probability verification only

No Lean installation is needed for these checks. From the repository root:

```bash
node analysis/sensitivity.js
node analysis/joined_cycle_replication.js
python3 analysis/independent_checks.py
python3 analysis/joined_cycle_exact.py
git diff --exit-code -- analysis/data analysis/figures
```

The first command regenerates the original sensitivity CSVs; the second uses their results and the same simulator to regenerate the separate replication CSV, 20 block records, original-stream overlap audit and the updated figure. The third checks the historical witness's exact probability, and the fourth enumerates both labellings and further cycle pairs with exact rational weights and independently replays the seed streams. The replication uses the fixed initial seed 1297369139 (0x4d544833), one continuous xorshift32 stream, and exactly 200,000 trials; expected count 14,161. The block states permit replay without reseeding the original execution. All datasets and both policies from the original experiments are retained. The scripts use no external dependencies.

The supplied benchmark CLI supports `--output results/my-experiment.csv` and `--help`; ordinary runs append to the active dataset. See [EXPERIMENTS.md](EXPERIMENTS.md) for timing protocols and interpretation.

## Archived primary experiments

The [manifest](ARTIFACT-MANIFEST.tsv) records exact run IDs, commit SHA, artifact IDs, SHA-256 and sizes for the three primary native sessions. The full downloadable archives contain raw Lean and Python data, timing data, logs, metadata and generated figures. Links (authentication may be required; original retention until 2 March 2027):

- [Session 1](https://github.com/edfiisher/MTH3022-Project/actions/runs/46957088311/artifacts/15646857581)
- [Session 2](https://github.com/edfiisher/MTH3022-Project/actions/runs/46958272347/artifacts/15647651262)
- [Session 3](https://github.com/edfiisher/MTH3022-Project/actions/runs/46959143357/artifacts/15646403934)

Archive ZIP SHA-256 applies to original ZIP bytes, not gh-extracted directories. Preserve these archives separately from newly measured results. Historical raw tables and environment metadata in analysis/data/native-* are extracted from logs; the full archive is the authoritative source. Additional CI replays are identified by commit and run ID, not merged into the primary results.

## Obtain verified results for the exact checkout

```bash
set -euo pipefail
git switch coursework-colouring-orders
git pull --ff-only
git status --short
HEAD=$(git rev-parse HEAD)
RUN=$(gh run list --workflow final-technical.yml --branch coursework-colouring-orders \
  --commit "$HEAD" --status success --limit 1 --json databaseId --jq '.[0].databaseId')
test -n "$RUN" && test "$RUN" != null
gh run view "$RUN" --json headSha,conclusion,url
NAME=$(gh api "repos/edfiisher/MTH3022-Project/actions/runs/$RUN/artifacts" \
  --jq '[.artifacts[] | select(.expired == false and (.name | startswith("final-technical-results-")))] | sort_by(.created_at) | last | .name')
test -n "$NAME" && test "$NAME" != null
if test -d results; then mv results "../results-backup-$(date +%Y%m%d%H%M%S)"; fi
mkdir -p results
gh run download "$RUN" -n "$NAME" -D results
test "$(cat results/final-verified-commit.txt)" = "$HEAD"
test "$(cat results/baseline-verified-commit.txt)" = "$HEAD"
# Retain the three original research sessions as separate subdirectories.
for id in 46957088311 46958272347 46959143357; do
  gh run download "$id" -D "results/history/$id"
done
```

If a matching successful artifact is unavailable, run the full verification command above on a clean checkout instead, and retain the primary archives separately. Do not reuse stale commit markers. A GitHub source-only ZIP excludes the ignored results/ directory.

## Packaging

The existing package_submission.py takes an output ZIP outside the repository and a nonempty evidence directory inside it. It collects tracked source/data, results/ (including ignored generated data) and the specified evidence directory, checks both commit markers and clean tracked files, rejects missing required evidence, symlinks and build directories, then tests the archive CRC. The CI packaging fixture uses synthetic evidence only and is not a submission archive. Actual AI evidence is supplied separately at the final submission stage; it is not included in the research branch at present. Once that directory is supplied:

```bash
python3 analysis/package_submission.py ../submission.zip ai-evidence
python3 - <<'PY'
from zipfile import ZipFile
with ZipFile('../submission.zip') as z:
    assert z.testzip() is None
    names=set(z.namelist())
    required=['analysis/MATHEMATICAL-RESULTS.md','analysis/EXPERIMENTS.md',
              'analysis/COMPLEXITY.md','analysis/REPRODUCIBILITY.md',
              'analysis/ARTIFACT-MANIFEST.tsv','analysis/references.bib',
              'analysis/data/native-all-three-runs.csv',
              'analysis/data/joined-cycle-replication.csv',
              'analysis/data/joined-cycle-replication-blocks.csv',
              'analysis/data/joined-cycle-stream-audit.csv',
              'analysis/data/joined-cycle-exact.csv',
              'analysis/figures/joined-cycle-failure.svg',
              'analysis/figures/native-paired-replication.svg',
              'results/environment.txt','results/full-verification.log',
              'results/axioms-baseline.log','results/representation-timings.csv',
              'results/observer-overheads.csv','results/strategy-timings.csv',
              'results/relabellings-lean.csv','results/relabellings-python.csv',
              'results/representations-lean.csv','results/representations-python.csv']
    assert set(required)<=names, set(required)-names
    for id in (46957088311,46958272347,46959143357):
        assert any(n.startswith(f'results/history/{id}/') for n in names), id
    assert any(n.startswith('ai-evidence/') for n in names)
    assert not any(n.startswith(('.git/','.lake/','.packaging-test-evidence/')) for n in names)
    print('ZIP integrity and required paths passed:',len(names),'files')
PY
unzip -l ../submission.zip
```

The archive structure checks cannot certify the authenticity of evidence; inspect the included content and full verification log. Reproduction includes all deterministic analysis and the pinned compiler; native timings are retained observations, not deterministic expected outputs.
