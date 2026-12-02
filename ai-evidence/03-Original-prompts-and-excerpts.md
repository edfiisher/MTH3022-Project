# Original prompts and selected original assistant excerpts
Date: 2 December 2026. Project-specific exchanges after 01-Initial-coursework-record.md.
Source: current coursework conversation. The following user messages are transcribed as visible, retaining original wording; extra blank lines are formatting only. Assistant excerpts are quotations from visible responses, **not complete replies**. The separate chronological record summarises the rest. For earlier messages which are only accessible as a conversation summary, see 02-Chronological-continuation.md; do not represent those as exact quotations. Full original chat export/screenshots still need adding by the student.

## Structural investigation
**Student (verbatim)**

Now that you've reviewed the work so far, can you go ahead and make the necessary corrections directly on GitHub?

Once you've done that, I'd like to take the mathematical investigation a bit further. A few things I'm particularly interested in:

- What actually changes when we relabel a graph? Can we isolate the effects of vertex ordering and graph representation?
- Can we prove a general relationship between the colours assigned and the number of colour tests performed?
- Why does smallest-last perform so well on crown graphs? Does this hold for larger crown graphs and different tie-breaking choices?
- Can we find examples of bipartite graphs where smallest-last fails to produce an optimal colouring?
- Can we extend our additional observer to better explain differences in computational cost between equivalent graph representations?

I'd like you to run further experiments, look for counterexamples and develop mathematical proofs where possible. Try to formalise the more interesting results in Lean.

Refer back to the lecture notes so we aren't spending time proving things Barrie has already covered. It would also be worth looking at some academic literature to see how our findings compare with existing research.

Feel free to pursue anything particularly interesting that comes up during the investigation, even if I haven't specifically mentioned it.

Make the necessary changes on GitHub, keep track of your findings and explain any assumptions or limitations. Be critical of your own results and verify them independently wherever possible.

I'm aiming for a high First, so I'd rather have a few genuinely interesting and well-supported mathematical results than loads of experiments that don't tell us much.

**Assistant (selected verbatim excerpts)**

> The fundamental distinction is between a graph \(G\), a vertex ordering \(\pi\), and its stored adjacency-list representation \(R\).

> A correction to the illustrative \(P_4\) diagram above: the second path should have vertex labels \((0,2,3,1)\) along the path, with corresponding colours \((0,1,2,0)\) under ascending-ID greedy. The theorem is unaffected, but the original diagram's labels did not give the claimed colouring.

> The new Lean proofs and observer extensions must therefore still be treated as provisional code.

## Extensions after builds 14/15
**Student (verbatim)**

I'm happy with the direction the investigation is taking. I'd now like to get as much of the remaining technical work done as possible in one go.

Please work through the following:

- We've now resolved the Lean compilation issues. GitHub Actions builds #14 and #15 both passed on commit `5c217a7`. Establish exactly which implementations, tests and mathematical proofs have been verified, update the documentation accordingly, and use this as our working baseline. Ensure subsequent changes continue to pass the build checks.
- Develop the mathematical results we've found so far into general theorems and formalise them in Lean where possible. I'm particularly interested in isomorphism invariance, the colour-test identity and the behaviour of crown graphs.
- Investigate the nine-vertex bipartite counterexample further. Can we establish whether it's minimal? Can we explain why smallest-last fails, and construct a larger family of graphs with similar behaviour?
- Extend the experiments to larger graphs, different densities and different tie-breaking choices. Use reproducible seeds and choose experiments that answer specific mathematical questions.
- Develop the additional observer further. Investigate whether its measurements explain computational cost better than the original observers, and compare this with actual execution times where possible.
- Analyse the results properly and produce figures and tables that would be useful in my report. Look for interesting relationships, exceptions and patterns rather than simply presenting raw data.
- Look through relevant academic literature to establish which of our results are already known, how they relate to existing research and whether we're investigating anything particularly interesting. Verify the references and save the relevant bibliographic details.
- Refer back to Barrie's lecture notes and the marking criteria throughout. I'd like the investigation to go beyond the taught material without becoming unnecessarily complicated.

Feel free to follow other interesting mathematical directions if something comes up. I'd rather investigate a few worthwhile questions thoroughly than produce hundreds of results with little mathematical significance.

Please make all necessary changes directly on GitHub. Keep the repository organised, save the experimental data and figures, document how to reproduce everything and maintain a record of any errors, corrections and limitations.

Before finishing, critically assess the work against each of Barrie's higher-band marking criteria and address any significant weaknesses that you can resolve. Actively look for flaws in the mathematical arguments, experimental methodology and interpretation of results. Verify findings independently wherever possible.

Don't repeat experiments or audits we've already completed unless there's a specific reason to question their validity. GitHub Actions is now working, although you may still need me to provide the compiler logs manually. Group related changes into sensible commits to minimise unnecessary build cycles. If native timing experiments require access to Codespaces, provide one consolidated set of commands for me to run.

Do not weaken mathematical statements or introduce incomplete proofs simply to achieve a successful build. Clearly distinguish experimentally supported conjectures, mathematical proofs and compiler-verified Lean proofs.

Keep the final response fairly concise. Put the detailed findings, mathematical arguments, data and documentation in the repository rather than reproducing everything in the chat. I want to make as much progress as possible without wasting tokens.

Bear in mind that the report has a strict ten-page limit. I'm aiming for a high First, so prioritise the most interesting and mathematically substantial findings rather than expanding the investigation unnecessarily.

I will write the report myself, so focus on giving me the strongest possible mathematical investigation to work from.

**Assistant (selected verbatim excerpts)**

> The most substantial new mathematical result is that **our nine-vertex bipartite counterexample is minimal**. This can be established by a general argument about minimum-degree cut vertices, rather than relying on exhaustive enumeration alone.

> I also corrected an initial experimental design weakness involving bipartition-ordered greedy colouring, ensuring that the revised experiments include a genuinely shuffled greedy baseline.

> I would now stop expanding the mathematical scope.

## Examiner review and sensitivity checks
**Student (verbatim)**

I think we've now got enough interesting mathematical directions, so I'd like to focus on strengthening what we've found and getting as close as possible to a finished technical investigation.

Please work through the following:

**Mathematical results and formal proofs**

- Verify the new Lean implementations and proofs. Prioritise completing the general theorems that explain our most interesting experimental results.
- Scrutinise the minimality argument for the nine-vertex counterexample, the infinite family of counterexamples and the failure probability formula. Check the assumptions carefully and actively look for cases that contradict our claims.
- Investigate the implications of the membership-comparison identity we derived. I'd particularly like to understand how much this tells us about computational complexity and whether it helps explain actual running times.
- Analyse the time and space complexity of our actual Lean implementations and compare these with the theoretical complexities given in Barrie's lecture notes. Account for the data structures and implementation choices we've made.
- Check the integrity of our Lean proofs using `#print axioms`. Make sure there are no incomplete proofs or unjustified assumptions. Don't weaken theorem statements simply to achieve a successful build.

**Experiments and analysis**

- Complete the native Lean timing experiments. Make the comparisons fair, account for ordering costs and observer overhead, and assess whether our additional observer explains runtime better than the original operation counts.
- Test how sensitive our conclusions are to different random seeds, graph sizes, densities, tie-breaking rules and other experimental choices.
- Analyse the results critically and produce a final set of figures and tables that would be useful in my report. Choose those that demonstrate something mathematically interesting rather than simply displaying the available data.
- Keep track of any conjectures that turned out to be false, unexpected experimental results and unsuccessful approaches. I think these could be particularly useful in demonstrating how the investigation developed.
- For each major finding, explain how strong the supporting evidence is and whether there are any circumstances in which the conclusion might not hold. Clearly distinguish exhaustive computational verification, statistical evidence, mathematical proofs and general Lean-verified theorems.

**Academic literature**

- Review our academic references and make sure we're accurately distinguishing established results from findings arising from our own investigation.
- Check that the references are genuine, relevant and correctly cited. Where possible, consult the original papers rather than relying on secondary descriptions.
- Refer back to Barrie's lecture notes throughout so that we aren't spending time establishing results that have already been covered.
- Don't exaggerate the originality or significance of our findings.

**Repository and reproducibility**

- Check the repository for incomplete proofs, unverified claims, inconsistencies, unnecessary files and reproducibility issues.
- Make sure someone could reproduce the investigation from a fresh copy of the repository. Test this wherever possible.
- Ensure all relevant datasets, figures, scripts, mathematical arguments and references are saved and organised properly.
- Create a summary linking each major finding to the relevant mathematical proof, Lean theorem, dataset, figure and academic reference, where applicable.
- Keep a factual record of significant AI-generated mistakes, how they were identified, how they were corrected and what verification was performed. This will be useful when I write my reflection on AI usage.
- Check that the final repository can be packaged for submission without accidentally excluding generated datasets or other important files.

**Preparation for the report**

- Identify the five most interesting mathematical findings from the entire project, rank them by their mathematical significance and relevance to the brief, and justify your choices.
- Put together a resource pack containing everything I'll need to write the report, including the strongest results, mathematical explanations, proofs, figures, references and limitations.
- Suggest how the findings could fit into a coherent ten-page report. I want the report to tell a mathematical story rather than read like a collection of unrelated experiments.
- Identify any results that are interesting but probably aren't worth including given the page limit.

**Final critical review**

Once you've done all of this, go back through the coursework brief and assess the project against each of Barrie's higher-band marking criteria.

Approach this as a demanding examiner. Identify what might prevent the project from achieving 27–30 marks out of 30 and address any remaining technical weaknesses that you can. Be critical of the mathematical reasoning, experimental methodology, interpretation of results and reproducibility.

I'd rather identify problems now than have Barrie identify them when marking the report. Don't give the project an inflated assessment simply because you've contributed to it.

Please make all necessary changes directly on GitHub and maintain successful Lean builds. Group related changes into sensible commits.

Don't repeat work we've already completed unless there's a genuine reason to question its validity. If you need me to run anything in Codespaces or retrieve GitHub Actions logs, give me one consolidated set of instructions.

Feel free to pursue any particularly interesting mathematical questions that arise, but avoid expanding the scope unnecessarily. We only have ten pages, and I'd rather have a few substantial, well-supported results than loads of findings that don't contribute much.

Keep your final response concise to minimise token usage. Put the detailed findings, mathematical arguments, data, figures and verification records in the repository rather than reproducing everything in the chat.

I'd like this stage to bring us as close as possible to a finished technical investigation. I will then focus on understanding the mathematics in detail and writing the report myself.

**Assistant (selected verbatim excerpts)**

> The new sensitivity experiments use a separate implementation and three additional seeds. I also regenerated six existing dataset and figure files from the committed JavaScript source and confirmed exact agreement.

> **I would not currently certify this as a 27–30/30 project.** The principal obstacle is the gap between the mathematical results and their formal Lean verification, followed by the absence of verified native timing measurements.

## Final formal verification and measurements
**Student (verbatim)**

I've checked GitHub Actions in my other conversation and confirmed that builds #24 and #25 both passed on commit `cc31665`. ChatGPT can now retrieve workflow runs and job results directly through the GitHub connection, so the previous compiler access limitation appears to have been resolved.

I'd like you to use this to finish the remaining technical work:

- Complete and verify the outstanding general Lean proofs, particularly the final-colouring identity. Prioritise the most mathematically significant results.
- Run the formal proof axiom audit and resolve any issues.
- Use GitHub Actions to execute the outstanding native timing experiments where feasible, retaining the raw data and environment metadata as downloadable artifacts.
- Analyse the actual timing measurements and update our figures, conclusions and report resources accordingly.
- Resolve any outstanding issues identified in your examiner review.
- Update the documentation to reflect what has genuinely been verified, including the latest successful builds.
- Test the final verification and submission packaging procedures as thoroughly as possible.

Please retrieve the GitHub Actions logs directly when debugging subsequent changes. Don't weaken theorem statements or introduce incomplete proofs to achieve successful builds.

I think we have enough interesting mathematical results now, so avoid starting any major new investigations unless they are necessary to resolve an existing weakness.

Make the necessary changes directly on GitHub and keep detailed results in the repository. Give me one consolidated set of instructions for anything that genuinely requires my intervention.

I'd like this to be the final major technical stage before I start learning the results in detail and writing the report.

**Assistant (selected verbatim excerpts)**

> All **13 named theorems passed the axiom audit**. Their dependencies are restricted to Lean's standard `propext`, `Classical.choice` and `Quot.sound`, with some requiring none at all. No unexpected axioms were reported.

> The exact theorem passed `#print axioms` with dependencies `[propext, Classical.choice, Quot.sound]`. No statement was weakened and no incomplete proof was introduced.

> This is a useful negative result. The additional observer distinguishes exact logical comparison costs, but those costs do not consistently predict elapsed time.

> All results have been checked against actual GitHub Actions logs. The third native timing run produced a larger positive runtime difference of approximately 4% at the largest graph size, qualifying the earlier results without establishing a consistent relationship between comparison counts and runtime.

## Closing technical investigation
**Student (verbatim)**

I'm happy with where we've got to, and I think we have enough mathematical results now. I'd like to draw the technical investigation to a close.

Before I start writing the report, please:

- Preserve the verified experimental results, native timing data, environment metadata and verification logs. Make sure I have clear instructions for downloading and retaining the GitHub Actions artifacts.
- Update the final report resource pack with the actual timing results, verified mathematical theorems, axiom audit and any remaining limitations.
- Check that every major claim we might include in the report is supported by the appropriate evidence.
- Create the AI evidence folder using the attached initial interaction record and continue documenting our conversations from where that record ends. Preserve original wording wherever accessible and clearly label any reconstructed or summarised exchanges. Include significant errors, corrections, research decisions and verification outcomes.
- Create a chronological AI usage log and index.
- Give me one consolidated set of instructions for creating and checking the final submission ZIP, including the actual AI evidence and all generated data.

Please avoid further changes to the verified mathematical implementations unless you identify a genuine error.

Finally, prepare a learning guide for me covering our main mathematical findings, how the algorithms work, the proofs, experimental methodology, complexity analysis and interpretation of the timing results.

I want to understand everything sufficiently well to explain and defend it independently. Identify any particularly difficult mathematical arguments that I should spend time working through.

Keep the detailed resources in GitHub and your response concise. I will write the report myself.

**Assistant response:** this closure record, evidence index, study guide, archived timing tables, final claim matrix and submission instructions. The final chat response should be retained with the original conversation rather than invented in advance.
