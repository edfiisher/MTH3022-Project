# Greedy graph colouring: order, representation and computational cost

MTH3022 Graphs, Networks and Algorithms, University of Exeter. A mathematical and computational investigation of ordinary greedy colouring, Welsh–Powell and smallest-last ordering, extending the supplied Lean graph assessment template. The project studies invariance under graph isomorphism, exact operation counts, structural examples and native execution costs.

## Research documentation

| Document | Contents |
|---|---|
| [Mathematical results](analysis/MATHEMATICAL-RESULTS.md) | General proofs, formal theorem statements and structural examples |
| [Implementation complexity](analysis/COMPLEXITY.md) | Time/space cost model for the actual Lean implementation |
| [Experiments and verification](analysis/EXPERIMENTS.md) | Experimental methodology, measured results, evidence and limitations |
| [Reproduction and archive procedure](analysis/REPRODUCIBILITY.md) | Build, checks, artifact retrieval and packaging |
| [References](analysis/references.bib) | Bibliography |

## Quick start

The project uses the Lean version pinned in lean-toolchain (4.33.1); no additional Lean packages are required. The supplied Codespace configuration installs Lean and the VS Code extension. From the repository root:

```bash
lake build
lake exe reportingTests
```

For the complete reproducibility procedure (requires Python 3 and Node.js on Linux):

```bash
set -o pipefail
mkdir -p results
bash analysis/verify-final.sh 2>&1 | tee results/full-verification.log
```

Run with a clean results/ directory; move existing measurements outside the repository first. Full verification includes native timings; deterministic dataset regeneration is tested separately. The mathematical implementation at 1780c83 passed the full 16-name axiom audit and native experiment workflow. See the [Actions runs](https://github.com/edfiisher/MTH3022-Project/actions) for checks on later commits.

## Repository layout

| Path | Purpose |
|---|---|
| LeanGraphAssessment.lean | Editable example and interactive colouring viewer |
| LeanGraphAssessment/Graph.lean, GreedyColouring.lean | Supplied graph representation and shared greedy engine |
| LeanGraphAssessment/Observers.lean, MembershipObserver.lean | Supplied event profiles and additional membership-comparison model |
| LeanGraphAssessment/ColouringOrders.lean | WP and SL order construction and concrete tests |
| LeanGraphAssessment/ColouringTheory.lean, StructuralTheory.lean, FinalColourIdentity.lean, RepresentationTheory.lean | Formal results and regressions |
| LeanGraphAssessment/StrategyTimings.lean, ColouringExperiments.lean, RepresentationTimings.lean | Exhaustive experiments and native timing harnesses |
| Benchmarks.lean, BenchmarkReporting/ | Supplied benchmark and reporting tools |
| analysis/ | Research documentation, independent implementations, deterministic datasets, figures and validation scripts |
| results/ | Generated raw results and verification logs; Git-ignored, retained via Actions artifacts |

To inspect the executable example, open LeanGraphAssessment.lean in VS Code with the Lean Infoview. Graphs use vertices Fin n (0,...,n−1); undirected edges appear in both endpoint neighbour lists. The example's #eval and by decide commands evaluate colourings, profiles and concrete checks. The colouringStepper widget replays the supplied event trace. Editing the example does not change benchmark workloads.

## Data and provenance

Committed analysis/data and analysis/figures contain deterministic experimental datasets, measured primary timing summaries and reproducible figures. Full raw datasets, logs and native environment metadata are available via the [artifact manifest](analysis/ARTIFACT-MANIFEST.tsv). Source-only GitHub downloads omit results/. Refer to the archive procedure for preserving generated evidence. The project was developed with AI assistance; the supplied template and original lecture material are distinguished from the additional research results. No research-priority claim is made.
