# MTH3022: Initial coursework AI interaction record

**Module:** Graphs, Networks & Algorithms  
**Project:** An empirical and theoretical exploration of greedy graph colouring algorithms  
**Date of coursework discussion:** 2 December 2026  
**AI tool:** ChatGPT  
**Repository:** https://github.com/edfiisher/MTH3022-Project  
**Working branch:** `coursework-colouring-orders`  
**Pull request:** https://github.com/edfiisher/MTH3022-Project/pull/1

## Status of this record

This is an AI-assisted retrospective reconstruction of the coursework-related exchanges in a longer conversation. It is **not a verbatim transcript**. The student prompts below have been edited for spelling, grammar and clarity without adding substantive requests or attributing mathematical insights to the student that were originally proposed by AI. The original prompts are preserved in Appendix A. Assistant responses are condensed accounts of the actual responses and tool actions; full code is retained in the repository rather than reproduced here. Unrelated quiz preparation has been excluded.

The original conversation and its full outputs should be retained separately. This record is intended as supporting evidence and a guide to the research process, not a replacement for the original outputs required by the assessment brief. Statements about completed work are distinguished from proposed investigations and unverified Lean code. No student verification or reflection is inferred merely from the AI's suggestions.

## 1. Starting the coursework

**Student prompt (edited):**

> I'd like to begin work on the coursework.

**AI response (reconstructed summary):**

The assistant recovered the five-page assessment brief and inspected the README and source files of the existing GitHub repository. It identified the submission deadline as noon on 8 January 2027, the 30% module contribution and the requirement to submit a typeset report of at most ten pages (excluding references) together with a zipped repository.

The assistant described the earlier repository setup and reported that the supplied template had previously compiled, reporting tests had passed and baseline benchmark data had been generated. These earlier results were reported from prior work, not independently rerun during this exchange.

The proposed research question was whether greedy graph colouring outcomes and computational costs are determined by the graph itself or by its representation and vertex order. The assistant suggested comparing ordinary greedy colouring, Welsh–Powell and smallest-last, measuring colour counts, neighbour inspections, colour tests and running times.

It inspected the supplied `Graph.lean` and `GreedyColouring.lean`, confirming that the existing code provides a finite graph representation, a common greedy engine and an observer mechanism. The suggested implementation would therefore supply new vertex orders rather than replace the greedy algorithm. Initially, the assistant asked the student to open Codespaces and run `git status` and `lake build`.

**Evidence:** assessment brief, pp. 1–4; [original README](https://github.com/edfiisher/MTH3022-Project/blob/main/README.md); [graph definitions](https://github.com/edfiisher/MTH3022-Project/blob/main/LeanGraphAssessment/Graph.lean); [greedy implementation](https://github.com/edfiisher/MTH3022-Project/blob/main/LeanGraphAssessment/GreedyColouring.lean).

## 2. Clarifying permitted AI assistance and implementing the algorithms

**Student prompt (edited):**

> Could you undertake these technical tasks directly? I spoke to Barrie, who confirmed that AI can assist extensively with the coursework, provided I write the report myself.

**AI response (reconstructed summary):**

The assistant agreed to assist with implementation, debugging, experiments, analysis and formal proof development, while explaining that the student remains responsible for writing the report, understanding the mathematics and critically evaluating and acknowledging AI contributions. The statement about the lecturer's clarification was supplied by the student; no independent correspondence with the lecturer was accessed.

The assistant created the branch `coursework-colouring-orders`, added `LeanGraphAssessment/ColouringOrders.lean` and updated the main Lean example to expose comparisons between the three algorithms. Welsh–Powell sorts vertices by decreasing degree. Smallest-last repeatedly removes a vertex of minimum degree in the remaining induced graph and reverses the removal order. Both implementations break degree ties by the smaller numerical vertex identifier and reuse the existing `runGreedy` engine.

The assistant added 15 concrete regression examples covering expected orders, permutations, proper colourings, colour counts and empty/singleton cases. It opened draft pull request #1, initially containing two changed files and 73 added lines. At this stage the GitHub Actions query returned no workflow runs, so the new tests and implementations were not compiler-verified.

The assistant proposed investigating relabelling, tie-breaking, operation counts and degeneracy across paths, cycles, trees, complete graphs, crown graphs and random graphs.

**Evidence:**

- `ef2873d1ed7426bdc79a76376965410b626c265f`: initial order implementations and regression tests.
- `4dc36ce548f377d5d96578dcd1b717b1643fa0bb`: import the new module and add comparison evaluations.
- [Draft pull request #1](https://github.com/edfiisher/MTH3022-Project/pull/1).

## 3. Extending the implementation and conducting experiments

**Student prompt (edited):**

> Please continue with the investigation.

**AI response (reconstructed summary):**

The assistant added an exhaustive Lean relabelling experiment, a separately executed Python reference implementation, an additional observer, a draft general colour-test proof, a native timing harness and reproducibility documentation. The underlying graph was held fixed while vertex identifiers were permuted, and ordinary greedy used ascending identifiers. Degree ties in the two other strategies were resolved using the same numerical convention.

### Experimental framework

The Python reference enumerated every permutation of each of eight graphs, running all three algorithms. It checked that every generated colouring was proper and that orders contained each vertex exactly once. The resulting dataset contained 44,160 permutations and 132,480 algorithm executions. Permutations are not necessarily distinct labelled copies, because graph automorphisms can yield identical labelled graphs.

The Lean implementation was designed to reproduce the same experiment. A comparison script matches rows by graph family, permutation and algorithm rather than enumeration index. At the end of the exchange, the Lean results had not been generated or compared with the Python data.

### Preliminary results reported by AI

| Graph | Ordinary greedy | Welsh–Powell | Smallest-last |
|---|---:|---:|---:|
| Supplied five-vertex example | 3–4 | 3 | 3 |
| Path P6 | 2–3 | 2–3 | 2 |
| Cycle C5 | 3 | 3 | 3 |
| Star K1,5 | 2 | 2 | 2 |
| Complete K6 | 6 | 6 | 6 |
| Complete bipartite K3,3 | 2 | 2 | 2 |
| Crown H3 | 2–3 | 2–3 | 2 |
| Crown H4 | 2–4 | 2–4 | 2 |

The table records the range of colour counts in the executed Python reference data. Welsh–Powell used three colours for 180 of the 720 relabellings of P6, despite its chromatic number being two. Smallest-last used two colours in every tested relabelling of P6.

On H4, ordinary greedy and Welsh–Powell had identical colour-count distributions: two colours in 30,240 cases, three in 7,200 cases and four in 2,880 cases. This is consistent with all vertices of a crown graph having equal degree under the chosen tie-breaking rule. Smallest-last used two colours for all 40,320 relabellings of H4. This observation was not treated as a proof of the general smallest-last conjecture.

### Operation counts and mathematical reasoning

The assistant identified a distinction between colouring quality and computational cost using stars K1,m. With zero-based colour identifiers, assigning colour k entails k+1 sequential candidate tests. This suggests the identity `T = n + Σ_v c(v)` for a full vertex order.

For a star with m ≥ 2 leaves, processing its centre first gives `T = 2m+1`, while processing a leaf first gives `T = m+2`. Welsh–Powell always processes the centre first. Under uniformly random ordinary greedy order, the expected number of tests is `(m²+4m+1)/(m+1)`. The ratio of the Welsh–Powell test count to the random-order expectation tends to two. This concerns greedy-phase colour-test counts, not total elapsed time or preprocessing cost. For K1,5 the observed means were 11 and 7⅔ respectively, approximately 43.5% more tests for Welsh–Powell.

The assistant also proposed a worst-case construction for crown graphs H_m = K_m,m minus a perfect matching. Alternating the two nonadjacent matched vertices a_i, b_i in pair order forces greedy to use m colours, while colouring one part before the other needs only two. Since crown graphs are regular, numerical tie-breaking can cause Welsh–Powell to exhibit the same behaviour. A concrete Lean witness for m=4 was drafted; a general formal proof was not completed.

### New observer and representation experiment

The supplied profile counts starts, neighbour inspections, candidate tests and assignments. The assistant proposed measuring the number of logical equality comparisons made by a sequential list-membership search, reconstructing the already-coloured neighbour list from the existing inspection events.

For the supplied five-vertex graph processed in ascending order, reversing all stored adjacency rows preserves the colouring and standard event counts but changes the modelled membership comparisons from 13 to 12. The assistant reported that 30 of the 120 vertex orders exhibit such a change. The model is a logical comparison count, not a direct measurement of CPU instructions or runtime.

### Formal proofs and timing

The assistant identified the supplied theorem `runGreedy_permutation_inspections`, which already establishes that neighbour inspections are invariant across permutations of a full vertex order. It drafted a new local theorem for the number of candidate tests needed to choose a colour. The global final-colouring identity and additional general theorems remained outstanding.

The timing harness was designed to measure order construction, colouring with a precomputed order, and end-to-end execution separately. It specifies one warm-up and seven batches of ten executions, retaining raw samples and using a strict checksum. No new native timings had been measured at the end of the exchange. The smallest-last implementation recomputes induced degrees; its runtime should not be confused with the optimal complexity achievable by other implementations.

**Repository evidence:**

| Commit prefix | Change |
|---|---|
| `3f62087` | Exhaustive Lean relabelling experiment and crown witnesses |
| `3734ee4` | Register experiment executable in Lake configuration |
| `48d8b80` | Python reference implementation and exact CSV comparison |
| `92d7a0a` | Python reference summary CSV |
| `78bd344` | Membership-comparison observer |
| `4fb4b5f` | Draft consecutive-candidate test-count proof |
| `607cc88` | Native timing harness |
| `2d3a444` | Integrate representation experiments, proof checks and timing mode |
| `c0d87ad` | Correct profile comparison to use decidable equality |
| `b772351` | Python representation reference experiment |
| `d0c1e12` | Methodology, limitations and reproduction instructions |
| `63ee09a` | Extend existing CI workflow with build and cross-language checks |

The pull request reached 14 commits and 12 changed files, with 687 added lines. CI still returned no workflow runs. The original main branch was left unchanged.

## 4. Clarifying submission evidence and developing the research further

**Student prompt (edited):**

> I have two questions. First, what exactly does the brief require regarding chat history and evidence of generative AI usage? Should this material be included in the zipped GitHub repository, and how should I document relevant conversations if individual sections cannot be exported directly? Second, what implementation work remains, and how could we extend the experimental results into a deeper mathematical investigation?

**AI response (reconstructed summary):**

The assistant explained that the submission ZIP must contain a folder of relevant AI interaction evidence and that unrelated or personal material may be redacted. It recommended preserving original outputs, keeping a chronological usage log and documenting verification failures and limitations. It distinguished the full submission archive from a GitHub source-only ZIP, because ignored output files may be missing from the latter.

The assistant checked pull request #1 and again found no available GitHub Actions workflow runs. It identified compiler verification, cross-language comparison, new general formal proofs, native timing measurements and final reproducibility checks as outstanding. Python reference results were distinguished from Lean results.

It proposed four extensions to the investigation:

1. Compare relabelling with transported vertex orders and independently varied adjacency-row representations. Investigate whether greedy colourings are invariant when the processing order is transported through the isomorphism.
2. Develop the crown graph worst-case construction and investigate the general smallest-last conjecture, including possible tie-breaking effects.
3. Extend the membership observer experiment to more adjacency permutations and test whether the extended operation model explains runtime better than the original profile.
4. Complement exhaustive small-graph experiments with larger graph families, reproducible seeds and separate measurements of preprocessing and greedy-phase costs.

The suggested report direction was *Beyond Colour Count: An Empirical and Formal Investigation of Invariance and Computational Cost in Greedy Graph Colouring*. The title and research direction were AI suggestions, not evidence of independent student authorship or completed work.

## 5. Organising future conversations and reconstructing this record

**Student prompts (edited):**

> This conversation contains a substantial amount of unrelated material. Would it be better to start a new chat for the coursework?

> How can I extract only the coursework-related messages from this conversation?

> Could we reconstruct the relevant record instead? That might be easier.

**AI response (reconstructed summary):**

The assistant recommended starting a dedicated coursework conversation or project, with the brief, repository and current priorities supplied as context. It advised retaining the earlier relevant exchanges, rather than treating the new conversation as the beginning of AI use. It discussed copying relevant messages or using a private account data export to recover original conversation records and warned against including unrelated private material in the submitted archive.

When asked about reconstruction, the assistant distinguished a verbatim transcript from a retrospective record, recommended Markdown and explained that invented prompts or rewritten responses must not be represented as original logs.

The student subsequently asked for this reconstruction with improved spelling and phrasing. The present document applies those editorial changes transparently, with the original wording retained below.

## 6. Verification and outstanding work

| Item | Evidence/status at reconstruction |
|---|---|
| Baseline template build | Previously reported; not rerun in these exchanges |
| New Lean algorithms and tests | Committed; compiler checks outstanding |
| Exhaustive Python reference | Executed; summary and raw data available |
| Lean exhaustive experiments | Code committed; execution and exact comparison outstanding |
| Membership observer | Code committed; model example checked in Python; Lean verification outstanding |
| Native timings | Harness written; new timing samples not yet collected |
| Colour-test identity | Mathematical reasoning and local Lean proof draft; general final-colouring formalisation outstanding |
| Crown graph results | General mathematical argument proposed; concrete formal witness drafted; general formal proof outstanding |
| Smallest-last crown optimality | Preliminary finite experimental evidence, not a general proof |
| Report | To be written independently by the student |

### Checks performed during reconstruction

The assistant read the saved Python reference CSV and counted 132,480 rows across 24 graph/algorithm combinations. It also independently recomputed the five-vertex representation example in Python: the colour vector `(0,1,2,0,1)` and nine colour tests were unchanged, the modelled membership comparisons were 13 versus 12, and 30 of 120 orders changed the comparison count. These are reconstruction-stage checks, not claims that the student performed those checks or that Lean verified them.

The assistant had previously described these technical results as verified only where execution evidence existed. In particular, the absence of a workflow result cannot establish a successful compilation. All uncompiled Lean proofs must remain labelled as drafts until checked. The existing supplied inspection theorem must be credited to the template rather than claimed as a new result.

### Reproduction commands (as proposed in the conversation)

```sh
git fetch origin
git switch coursework-colouring-orders
lake build
lake build colouringExperiments
lake exe colouringExperiments
python3 analysis/reference_experiment.py --compare results/relabellings-lean.csv
python3 analysis/representation_experiment.py
lake exe colouringExperiments --timings
```

These are proposed commands, not a record of their successful execution. See `analysis/README.md` in the coursework branch for additional details. Preserve raw results and environment metadata in the final ZIP, as well as relevant AI outputs and interaction evidence.

## Appendix A. Original student prompts (verbatim)

The following are the original messages from the coursework portion of the source conversation, in order. They are retained to distinguish the historical record from the edited reading version above.

1. “I need to start the coursework”

2. “Cant you do all of that? I spoke to Barrie and he said you can do pretty much everything but just I need to write the report”

3. “Keep going”

4. “Two things, what does the brief say about uploading our chat history? And you know, like is it a part of the zipped GitHub repository? Is that how this works? You know, it says I need to document my usage of generative AI, but I'm not exactly certain how that works in practice because I know, for example, that I can't download like specific chat history. So I'm not really sure how that works. And what exactly is left to do in terms of anything on the GitHub, the coding for instance? And how can we take the results further?”

5. “I have way more than this chat than just this project. Shall I start a new chat”

6. “Ok how do I download the chat history from this chat that it only relevant to the courseowkr”

7. “Can we just recreate it instead? Might be easier”

8. “Can you reconstruct the record but fix my spelling mistakes, and make me sound more intelligent”

## Appendix B. Supporting materials

- University of Exeter, MTH3022 Summative Project, `ProjectBrief2026-7.pdf`, especially pp. 2–5.
- GitHub coursework branch: https://github.com/edfiisher/MTH3022-Project/tree/coursework-colouring-orders
- Pull request and commit history: https://github.com/edfiisher/MTH3022-Project/pull/1
- Reproduction notes: https://github.com/edfiisher/MTH3022-Project/blob/coursework-colouring-orders/analysis/README.md
- Reference summary: `analysis/relabellings-summary.csv`.
- Raw reference dataset: `relabellings-python.csv` (or compressed CSV), to be included with final research data.
- Original conversation and full prompt outputs: retain separately; this document contains edited prompts and summaries only.