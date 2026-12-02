#!/usr/bin/env bash
# Execute from the repository root. Retain every diagnostic. No hidden success.
set -euo pipefail
mkdir -p results
{
  git rev-parse HEAD
  git status --short
  lean --version
  lake --version
  python3 --version
  node --version
  uname -a
  lscpu
} >results/environment.txt 2>&1
lake build
lake build benchmarks colouringExperiments +LeanGraphAssessment.StructuralTheory
lake exe reportingTests
lake exe colouringExperiments
python3 analysis/reference_experiment.py --compare results/relabellings-lean.csv
python3 analysis/representation_experiment.py --compare results/representations-lean.csv
python3 analysis/structural_checks.py
python3 analysis/transport_checks.py
python3 analysis/independent_checks.py
node analysis/extended_checks.js
node analysis/sensitivity.js
git diff --exit-code -- analysis/data analysis/figures
lake env lean analysis/lean-audit/Axioms.lean 2>&1 | tee results/axioms-baseline.log
python3 analysis/audit_axioms.py results/axioms-baseline.log
# Optional work: preserve a failing diagnostic, but still collect timing evidence.
status=0
if lake env lean analysis/lean-drafts/FinalColourIdentity.lean 2>&1 | tee results/final-colour-proof.log; then
  python3 analysis/audit_axioms.py results/final-colour-proof.log --draft || status=1
else
  status=1
fi
if lake build representationTimings 2>&1 | tee results/native-build.log; then
  if lake exe representationTimings 2>&1 | tee results/native-run.log; then
    python3 analysis/independent_checks.py results/representation-timings.csv | tee results/representation-timing-summary.txt || status=1
  else
    status=1
  fi
else
  status=1
fi
lake exe colouringExperiments --timings
lake exe benchmarks --help
# Original benchmark includes ignore/profile/trace observer overhead; run using documented default.
lake exe benchmarks
exit "$status"
