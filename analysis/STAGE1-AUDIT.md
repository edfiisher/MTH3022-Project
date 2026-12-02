# Stage 1 audit (2026-12-02; AI-assisted working evidence)

Historical record: the original compiler blocker below was subsequently resolved according to the student's report of successful Actions #14 and #15 at 5c217a7. See BASELINE-AND-EXTENSIONS.md for current status. Do not treat historical outstanding items as the current baseline.

Baseline: 63ee09a886167773dc431b276b79a0664689eb38.
Lecture Algorithms 4.6 and 4.9 agree with the ordering implementations for simple undirected graphs. Numerical ID tie-breaking is an implementation choice. Both use the supplied greedy engine. Static review is not compiler verification.

## Corrections
- c3b0713: representation comparison now explicitly requested with --compare and rejects duplicate keys; previously a missing Lean CSV silently skipped comparison.
- 42c05df: CI explicitly requires representation comparison and adds push/manual triggers.
- 131340f: reproduction instructions updated.

## Evidence
Earlier independently executed JavaScript enumeration reproduced all 24 committed Python aggregate rows across 132480 executions. This is aggregate agreement, not row-wise Lean agreement. A separate simulation in Stage 1 checked the membership observer's reconstructed list against direct sequential search for both original and reversed rows across 3000 vertex orders. No mismatches in colouring, candidate tests or modeled comparison counts. Row reversal changes comparisons in 30/120 template orders (delta +/-1), and 0/720 for each of path6, star6, crown6 and complete6. These simulations were AI-generated and are not independent human review.

The supplied greedy engine retains adjacency order and multiplicity. For a simple graph and complete order, each edge contributes once to the length of the already-coloured-neighbour lists; inspections total 2|E|. Candidate tests equal n + sum of zero-based assigned colours. Membership comparisons count first occurrence positions of rejected colours plus |E| from absent-candidate searches. The latter two global identities have mathematical arguments but are not yet formally verified in Lean. The local candidate-test proof is a draft. Do not treat the membership model as CPU instructions or elapsed time.

Relabelling enumerates permutations, not independent samples; each distinct labelled copy has equal automorphism multiplicity. Regular graphs make Welsh-Powell identical to ascending-ID greedy under the specified tie-break. Row reversal is one representation intervention, not exhaustive over adjacency-list permutations. The smallest-last implementation is a naive residual-degree recalculation, not an optimal-complexity implementation.

## Verification gates
No Lean/lake/elan on local executable path; direct Git access failed DNS. GitHub returned no workflow runs or statuses for the baseline; no runs observed for 131340f at time of check. No compiler diagnostics available. No Lean proof or regression newly certified. Run lake build, lake build colouringExperiments, lake exe colouringExperiments, both explicit Python comparisons, and lake exe reportingTests in Codespaces or Actions. Do not proceed to timing conclusions before correctness checks. Preserve exact logs, commit SHA, toolchain, raw CSVs and AI interaction evidence. Fixed timing sequence, fixed batch size, incomplete environment metadata remain limitations.

The student must write their own report and critically assess these AI contributions.
