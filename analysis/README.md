# Coursework investigation notes (AI-assisted, not report text)

**Current verification:** see [FINAL-VERIFICATION.md](FINAL-VERIFICATION.md) for directly verified build/log evidence, general Lean theorems, two measured timing runs, and submission steps. Earlier stage status descriptions are historical.

## Reproduce

From the repository root, with the pinned Lean toolchain:

```sh
lake build
lake build colouringExperiments
lake exe colouringExperiments
python3 analysis/reference_experiment.py --compare results/relabellings-lean.csv
python3 analysis/representation_experiment.py --compare results/representations-lean.csv
lake exe colouringExperiments --timings
```

Baseline 5c217a70c50efe7d736cff7412fba551d38c043f: the student reports Actions #14 and #15 passed. See BASELINE-AND-EXTENSIONS.md for the exact workflow coverage and verification limits; raw logs have not been retrieved by the AI. Native timing results remain outstanding. The committed Python aggregate results are in relabellings-summary.csv.

The full reference data has 132,480 rows: 44,160 permutations, each tested by
three algorithms. These are permutations, not distinct labelled graphs:
automorphisms can duplicate labelled copies with equal multiplicity.
The permutation maps new vertex IDs to old IDs, and the reference comparisons
use the permutation itself as a key, not its enumeration index.

Keep all results files and environment metadata in the final coursework ZIP;
the original .gitignore excludes results/. Preserve AI interaction logs, as
the brief requires. These notes are for understanding and critical evaluation;
write the report independently.

## Design decisions

* Graphs are simple, undirected, materialised adjacency lists.
* Numerical vertex IDs break degree ties in both new order generators.
* Ordinary greedy uses ascending IDs; all three use the unchanged greedy engine.
* The exhaustive experiment holds the underlying graph fixed and relabels IDs.
* A separate experiment reverses stored neighbour rows while holding graph and
  colouring order fixed; this isolates representation rather than order.
* Counts describe greedy-phase events, excluding ordering work. Native timing
  separately measures order construction, precomputed-order colouring, and
  end-to-end execution. Seven batches of ten operations, one warmup, strict
  checksums, ignore observer; no timing conclusions until measurements exist.
* Timing comparison requires consistent hardware/environment and should report
  the batch median divided by ten, with variability from the raw samples.
  Record CPU, OS and compiler version and avoid concurrent workloads.

## Mathematical observations and proof targets

1. Barrie's existing runGreedy_permutation_inspections already proves that
   inspections equal totalOutDegree for a vertex permutation. For a simple
   undirected graph this equals twice the edge count. Cite it as supplied,
   not a new theorem. All reference cases agree with this invariant.
2. New candidate-test identity: selecting zero-based colour k takes k+1 tests,
   since candidates are tried consecutively starting at zero. On a complete
   vertex permutation this yields T = n + sum_v c(v). The local Lean proof is in ColouringTheory.lean, and the general assignment-budget theorem is in StructuralTheory.lean; both were in the reported passing baseline. The final-colouring bridge has a separate unverified proof attempt in analysis/lean-drafts.
3. Star K_(1,m), m >= 2: if the centre is processed first, it gets 0 and all
   leaves get 1, so T = 2m+1. Otherwise the centre gets 1 and all leaves 0,
   giving T = m+2. All orders use two colours. Welsh-Powell always processes
   the centre first, thus increases mean greedy-phase tests relative to
   uniformly random ordinary greedy. This shows colour count and operation
   count are different performance measures.
4. Crown H_m = K_(m,m) minus a perfect matching, m >= 2: processing the matched
   pairs a_i,b_i consecutively gives both vertices of pair i colour i-1.
   Inductively each sees every earlier colour on opposite-part neighbours,
   while the two vertices of the same pair are nonadjacent. Thus greedy uses
   m colours despite chi=2. Processing all A then all B uses two colours.
   Welsh-Powell does not change ascending order on this regular graph with
   the chosen tie-break. Formal witness for m=4 included; general proof not
   yet formalised.
5. Smallest-last used two colours on every tested crown relabelling for m=3,4.
   The general paper proof, covering all sizes and tie choices, is in STRUCTURAL-INVESTIGATION.md; not yet a general Lean theorem.
6. The supplied five-vertex graph, original order [0,1,2,3,4], has the same
   colouring and standard event counts with reversed neighbour rows, yet
   the modeled short-circuit equality comparisons change from 13 to 12.
   The observer reconstructs the ordered list of previously coloured
   neighbours. This models sequential membership comparisons, not actual
   CPU instructions or execution time.

## Scope and limitations

The graph families and sizes were chosen for exhaustive, interpretable results.
They are not a representative sample of arbitrary graphs. The smallest-last
implementation recomputes remaining degrees and uses list membership; its
timings cannot be interpreted as the best achievable complexity of the abstract
algorithm. Separately measure preprocessing and greedy work.

For the new experiments run `node analysis/extended_checks.js`. The raw CSV, summary CSV and SVG are committed. See BASELINE-AND-EXTENSIONS.md for proofs of minimality, the two-cycle family probability, and a consolidated native verification/timing protocol.

## Final verification and report resources
See [FINAL-REPORT-RESOURCES.md](FINAL-REPORT-RESOURCES.md) (finding-to-evidence map, critical review, scope and consolidated commands), [COMPLEXITY.md](COMPLEXITY.md), [AI-ERROR-LOG.md](AI-ERROR-LOG.md), references.bib. Sensitivity data and figure regenerate with `node analysis/sensitivity.js`. Current Lean and timing status is provisional after the student-reported passing 5c217a7 baseline. Run `bash analysis/verify-final.sh` with pipefail and capture logs before submission. Do not submit a failing proof as verified.

## Closing resources (current)
[Final verification](FINAL-VERIFICATION.md) • [Claim/evidence matrix](CLAIM-EVIDENCE.md) • [Learning guide](LEARNING-GUIDE.md) • [Submission procedure](SUBMISSION.md) • [AI evidence](../ai-evidence/README.md). No executable or proof changes in closure documentation. See artifact manifest for the three preserved primary native sessions and exact SHA-256 values.
