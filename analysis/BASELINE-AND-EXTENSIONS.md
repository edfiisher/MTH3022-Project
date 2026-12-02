# Baseline and mathematical extensions (AI-assisted, working research notes)

> Historical stage record. Current compilation, proof, axiom, timing and packaging evidence is in [FINAL-VERIFICATION.md](FINAL-VERIFICATION.md). The final-colour proof has been promoted to LeanGraphAssessment/FinalColourIdentity.lean; general transport proof compiled in final technical run #2.
## Verified baseline and provenance
Exact baseline: 5c217a70c50efe7d736cff7412fba551d38c043f. Student confirms Actions #14 and #15 passed on this commit; the connector returned no run records, so individual job logs were not independently inspected. On the condition those runs completed the checked-in workflow successfully, the following are compiler-verified at that exact commit:
- lake build: supplied graph/greedy/observer/visualisation imports and ColouringOrders; Welsh–Powell and smallest-last concrete order, permutation, properness, colour-count and boundary regressions.
- lake build benchmarks: supplied native benchmark executable compiles (no timing performed).
- lake build colouringExperiments: experiment executable, ColouringTheory.chooseFrom_range_tests and chooseColour_tests, MembershipObserver concrete regressions (13 vs 12 total; 7 accepted in both; 6 vs 5 rejected), graph families and crown4 worst-order witness.
- lake exe colouringExperiments and two Python comparisons: 132480 relabelling rows matched by family/permutation/algorithm (not enumeration index); 3000 representation rows matched by family/order. Python comparison rejects missing requested files and duplicates.
- structural_checks.py and transport_checks.py: crown finite checks, 9-vertex witness, 210 multisets, 14400 transported-order cases.
- lake env lean LeanGraphAssessment/StructuralTheory.lean: bipartite witness proper 2-colouring, smallest-last proper 3-colouring, exact deletion order and 15 tests; inspectEntries_preserves_tests and greedy_tests_assignmentBudget. The latter is a general theorem on actual assignments, not yet the final-colour-map identity.
- lake exe reportingTests: supplied reporting test suite.
No general properness or ordering permutation theorem was thereby proved merely because concrete regressions passed. No native timing result established. Preserve the Actions logs in the final ZIP. Subsequent changes require fresh checks. The AI could not execute Lean locally (no Lean/Lake/Elan and DNS failure).

## Minimal bipartite smallest-last failure: order nine
For a bipartite graph, if deletion never splits an existing connected component, reverse insertion within each original component grows a connected subgraph. Inductively each new vertex has a previously coloured neighbour in its opposite part (except the initial singleton), so receives the consistent binary colour. Different components are independent. Therefore a failure implies that some residual connected component C has a cut vertex v selected for minimum-degree deletion. Its degree d is at least 2 and is minimum within C (also minimum globally). Every vertex of C has degree at least d.

Every component D of C-v has at least four vertices:
* Size 1 implies a vertex of degree 1.
* Size 2 implies an edge; at most one endpoint is adjacent to v by bipartiteness, so the other has degree 1.
* Size 3 implies a path, since the graph is connected and bipartite. Both endpoints must be adjacent to v (otherwise degree 1), while the middle cannot be adjacent to v by bipartiteness. The middle has degree 2. A further component of C-v attaches to v, so d>=3, contradiction.
At least two such components exist; |C|>=1+4+4=9. Thus every bipartite graph on at most 8 vertices is easy-to-colour under SL, even disconnected or edgeless (in the latter case one colour, or zero for the empty graph). The baseline nine-vertex witness attains the bound.

Independent finite test in extended_checks.js enumerates all cross-edge masks for nonempty parts a<=b, a+b<=8; 108622 bipartite constructions (not distinct unlabelled graphs), zero connected graphs with a minimum-degree cut vertex. This checks the obstruction, not every deletion sequence; theorem supplies the implication.

## Infinite family and exact probability
Join two even cycles of lengths a,b>=4 by a new vertex z adjacent to one vertex in each cycle. The graph has n=a+b+1 and chromatic number 2. The connector and all but the two attachment vertices have degree 2; attachments have degree 3. Deleting z first is permitted. The cycles then peel independently, with each final surviving vertex able to lie in either bipartition class. Choose opposite colour orientations for the two neighbours of z to force colour 2 on z, proving every family member slightly hard-to-colour (SHC). Choices giving matching orientations use two colours.

Under uniformly random choices among current minimum-degree vertices, the exact probability of failure is 1/[2(n-2)]. Proof: if a non-connector is removed first, an opened cycle is a path attached to the rest through its attachment vertex. Degree-one vertices are peeled before any degree-two vertex until the opened cycle and connector disappear; no connected component splits. The remaining cycle also peels without splitting. If z is removed first (probability 1/(n-2)), the two disjoint cycles have binary colours, and independent one-step rotations of either cycle preserve the deletion law while flipping its final colour orientation. Thus the four orientation combinations are equiprobable, two of them incompatible at z. This argument does not require independence assumptions about the order of interleaving components. Separate Python exhaustive recursion over every valid witness deletion sequence, weighted by reciprocal tie count at every step, returned exactly Fraction(1,14). Fixed shuffled priority is a different probability law; do not apply the formula to it without proof.

## Representation cost: binary-colouring special case
If the output uses at most two colours, every previously coloured neighbour of a colour-1 vertex has colour 0, at least one exists, and its first rejected search costs exactly one comparison. Colour-0 vertices have no rejected tests. Thus M=|E|+n_1 for a simple undirected graph under a full order, and row permutations cannot change M. This explains the many zero-spread cases even on dense graphs. Three or more colours are necessary, not sufficient, for nonzero spread. Existing exact min/max formulas are more informative than reversal. On the balanced complete tripartite graph with part size m and part-ordered greedy colouring, interleaving 0 and 1 neighbours of the final part achieves M_min=3m^2+4m, block ordering achieves M_max=4m^2+3m (difference m(m-1)). Both have T=6m, I=6m^2, identical assignments, and exactly 3m^2 accepted comparisons. This is the matched native timing test: standard observer predicts equality, extra observer predicts different membership work. It does not prove elapsed time differs; cache effects and colour-map lookup may also depend on traversal order.

## New experiments and results
Run node analysis/extended_checks.js (no dependencies). Raw data analysis/data/extended.csv (4640 executions), aggregate analysis/data/extended-summary.csv, SVG analysis/figures/representation-spread.svg. Fixed 32-bit mixed generator with seed per graph/trial. 128 independent generated bipartite instances (16 per n=40/80, p=.05/.15/.4/.8); same graph across 5 strategies (part-first control, shuffled greedy, decreasing-degree with shuffled priority, SL with fixed shuffled priority, SL uniform per-step ties). Density p is cross-edge probability, not density relative to all vertex pairs. All properness, test identity, accepted comparison counts and bound containment checked. 4000 further joined-cycle runs (500 per size/tie policy). The first experimental commit used nearby LCG seeds and a potentially misleading part-first greedy label; corrected in afdf33a with mixed generator, shuffled greedy and WP tie priorities, and informative WP figure. Report revised data only.

- Across 256 SL executions on generated graphs, one used more than two colours (n=80,p=.05, per-step), and it had a cut deletion; 0/128 fixed-priority failures. This supports, does not prove, a population frequency. Many graphs disconnected, and 16 per cell is exploratory only.
- Shuffled greedy fails frequently: 16/16 at n=80,p=.05 and .15; WP 15/16 and 12/16 respectively. Part-first always uses at most 2 by construction and is an oracle-like control, not a fair blind heuristic.
- For n=80, p=.4, random greedy mean exact spread 292.3125; WP 24.0625; both SL rules zero. At p=.8 WP mean spread 128.625 despite only 1/16 using >2 colours; inspect outlier instead of treating the mean as typical. The SVG is an exploratory mean, not confidence intervals or native speed.
- Joined-cycle per-step failures: 40/500 (n=9), 23/500 (13), 21/500 (17), 9/500 (31). Exact probabilities 1/14,1/22,1/30,1/58. Fixed-priority failures 32,38,11,10 of 500 respectively. All failures require a cut deletion, but cuts may colour optimally. Counts are seed-specific; don't conclude one tie law is universally superior.
- Data stored in Git; graph construction and tie choices reproducible from seeds and exact code. CSV does not store every edge or order explicitly. JS reference is not a Lean cross-check for new large experiments. Prior exhaustive Lean/Python comparison applies to baseline only.

## Formalisation and native measurements
Preserve the baseline source unchanged. analysis/lean-drafts/FinalColourIdentity.lean contains an uncompiled full-statement proof attempt: prove colour-map preservation for inspect/choose operations, preservation of a vertex not in remaining order, bridge assignment budget to final colours for duplicate-free order, then sum. No admitted proof; not part of the certified build. For an order permuting finRange, order.length=n and the sum enumerates all vertices. Isomorphism equivariance and general crown optimality remain mathematical proofs, not Lean theorems. Their appropriate formalisation would require a representation-independent adjacency relation, transported orders, and induction over residual sets; avoid replacing them with unrelated finite propositions.

RepresentationTimings.lean is a new optional native target, pending compilation. It alternates matched min/max blocks, checks the cost predictions and identical colourings, warms up, calibrates a common batch size, times using ignore observer, retains 15 paired blocks per size and checksums. No native results yet. Native timing protocol from repository root, using bash:
```bash
git switch coursework-colouring-orders
git pull --ff-only
set -euo pipefail
mkdir -p results
{
  git rev-parse HEAD
  lean --version; lake --version; node --version; python3 --version
  uname -a
  lscpu
  lake build
  lake build benchmarks colouringExperiments
  lake env lean LeanGraphAssessment/StructuralTheory.lean
  lake exe reportingTests
  lake exe colouringExperiments
  python3 analysis/reference_experiment.py --compare results/relabellings-lean.csv
  python3 analysis/representation_experiment.py --compare results/representations-lean.csv
  node analysis/extended_checks.js
  python3 analysis/independent_checks.py
  git diff --exit-code -- analysis/data analysis/figures
  lake build LeanGraphAssessment.StructuralTheory
  lake env lean analysis/lean-drafts/FinalColourIdentity.lean
  lake build representationTimings
  lake exe representationTimings
  python3 analysis/independent_checks.py results/representation-timings.csv
  lake exe colouringExperiments --timings
} 2>&1 | tee results/full-verification.log
```
Run sequentially on quiet hardware; if draft compile fails preserve diagnostics and repair without admitting proofs, then resume timing separately. For paired timing use median of (max-min)/batch per size, with IQR and raw paired scatter; compare sign/magnitude against predicted extra comparisons. Do not pool sizes for an unadjusted correlation. Original observer counts constant within each pair, so cannot discriminate them; membership cost can, conditional on real timing data. Do not infer causal CPU instruction count or claim runtime advantage without measurement.

## Bibliographic verification and scope
Welsh & Powell (1967), Computer Journal 10(1), 85-86, https://doi.org/10.1093/comjnl/10.1.85. Matula & Beck (1983), JACM 30(3), 417-427, https://doi.org/10.1145/2402.322385; efficient SL implementation exists, ours recomputes residual degrees. A. Bickle (2026 volume, online 26 Oct 2025), Small hard-to-color graphs for the SL algorithm, JCMCC 128, 143-149, https://doi.org/10.61091/jcmcc128-08, publisher full HTML https://combinatorialpress.com/jcmcc-articles/volume-128/small-hard-to-color-graphs-for-the-sl-algorithm/. Section 3 explicitly notes min-degree cut-vertex mechanism and credits earlier work for no bipartite HC graphs. Its reference [3] is P. Hansen & J. Kuplinsky, Slightly hard-to-color graphs, Congressus Numerantium 78 (1990), 81-98; bibliographic details from Bickle, original not inspected. No priority/novelty claim. Bickle defines SHC/HC/EC and warns uniform deletion choices differ from uniform sequences; adopt terminology and cite. Barrie's Algorithms 4.6/4.9 and Proposition 4.7 already cover basic algorithms and bound; do not devote report space to reproving them.

## Higher-band critical assessment
Investigation/initiative: strong focused questions, exact representation range and minimal witness with general family; student's own critical judgement remains necessary.
Experimental design/analysis: paired interventions, controlled seeds, exhaustive small checks and exact theory; exploratory density samples limited, no native measurements yet. Corrected initial confounding baseline and weak generator.
Mathematical reasoning/accuracy: general mathematical arguments and reported compiled local/assignment budget theorem; final-colouring bridge and general isomorphism/crown formal proofs unverified. This remains the key higher-band risk.
Implementation/reproducibility: baseline reportedly passes, new CSV and code retained, optional targets need actual compiler check. Retain workflow logs and ignored results/ in ZIP.
Critical use of AI: document incorrect initial diagram, prior stale verification labels, corrected seed/order design, inability to compile locally, independent checks and human validation. Student must verify proofs and write own reflection; AI cannot establish intellectual ownership.
Communication/presentation: 10 pages excluding references, no title page/contents. Focus on equivariance plus cost bounds (one table/figure), crown vs minimal witness and family probability (one figure/table), formal theorem and native timing only if verified. Keep code/raw data in repo. Do not claim a mark without the student report.

Independent Python checker (analysis/independent_checks.py) actually executed locally: exact witness probability 1/14 and direct sequential membership scan agrees with both tripartite formulas for m=1,2,8,16,32,64. The optional timing-summary reader is not tested on actual native data because none exist. CI now regenerates the extended CSV/figure and rejects changes, then executes the independent checks. New CI results remain outstanding. The optional proof and timing targets deliberately remain outside the passing baseline checks until compiler output is available.

## Final-stage update
See FINAL-REPORT-RESOURCES.md, COMPLEXITY.md and AI-ERROR-LOG.md. The newer consolidated verification script supersedes the earlier shell block. Latest CI not yet confirmed; named axiom audit added, final-colour proof still isolated. Sensitivity and controlled Q checks supplement this earlier dataset. No native timings yet.
