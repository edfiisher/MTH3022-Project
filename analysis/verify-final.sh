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
lake build benchmarks colouringExperiments +LeanGraphAssessment.FinalColourIdentity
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
git rev-parse HEAD > results/baseline-verified-commit.txt
# Transport theorem is a full-statement attempt, checked separately from the certified baseline.
status=0
if lake env lean LeanGraphAssessment/RepresentationTheory.lean 2>&1 | tee results/transport-proof.log; then
  :
else
  status=1
fi
if lake build representationTimings 2>&1 | tee results/native-build.log; then
  if lake exe representationTimings 2>&1 | tee results/native-run.log; then
    python3 analysis/timing_analysis.py || status=1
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
if [ "$status" -eq 0 ]; then
  git rev-parse HEAD > results/final-verified-commit.txt
fi
exit "$status"
