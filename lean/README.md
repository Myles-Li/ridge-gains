# Lean verification of ridge gains and decision certificates

[Manuscript](../output/pdf/ridge-gains.pdf) · [Main theorem](Ridge/Gap.lean) · [Audit declarations](Audit.lean) · [Recorded run](check.txt)

## Replay

Use Lean 4.33.1 with the pinned mathlib revision in [lakefile.toml](lakefile.toml). From this directory, with Elan and Python 3.10 or newer available, run

```sh
lake exe cache get
lake env python3 -B replay.py
```

The first command obtains mathlib's compiled dependencies. The second compiles each of the 27 library source files in dependency order using one Lean worker, writes the outputs to a fresh temporary directory and runs [Audit.lean](Audit.lean). The recorded run used the cached dependencies at the locked revisions. Only `propext`, `Classical.choice` and `Quot.sound` are allowed in the 52 reports. The replay also runs the Lean packet reader on the included synthetic certificates. No raw datasets, trained model or numerical solver are needed.

For normal interactive development, use `lake build` followed by `lake env lean Audit.lean`. For the explicit serial replay with dependencies already on `LEAN_PATH`, run `python3 -B replay.py` directly with the pinned Lean executable on `PATH`.

## Read the proof

Theorem 1 compares two questions about a candidate whose generating weights are hidden. Could any nonnegative output vector fit the observations and achieve a high gain? Could one ReLU on the given inputs do so? [Gap.lean](Ridge/Gap.lean) proves the quantitative distinction at the level of individual candidates.

* [Model](Ridge/Model.lean) defines signed literals, three-literal clauses, real hidden parameters, rectification, the tail rows of Table 3, both observed statistics and the trial denominator. The observed outputs are exactly 1 and 2. The lemma `normalize` shows why these fix the bias and first weight. The remaining weights are arbitrary reals. Tags can be any numbers in the closed unit interval.
* [Scale](Ridge/Scale.lean) and [Labels](Ridge/Labels.lean) check the scales, the residual and label bounds given the row types and total masses, and the strictness and injectivity of the paper's tag values. There are $k$ sign coordinates including the switch, $m$ clauses, $M=8+4k+m$ switch groups and $N=5M$ observations. The hypotheses are $k\ge2$ and $M\ge48$.
* [Witness](Ridge/Witness.lean) constructs exact feasible activations. [Refit](Ridge/Refit.lean) solves the two-variable minimization in the denominator and proves global optimality by completing squares. The fitted values on the two classes of rows are $b$ and $b+h$.
* [Rows](Ridge/Rows.lean), [Bounds](Ridge/Bounds.lean), [Rounding](Ridge/Rounding.lean) and [Sound](Ridge/Sound.lean) treat every real completion. In place of the clipping argument in Section 6, the Lean proof directly bounds squares of the perturbed rows and uses the missing energy of a single sign pair. Every sign coordinate has magnitude at least $0.99$. For an unsatisfiable formula the switch must be low. Each group then costs at least two against every constant fit.
* [Gap](Ridge/Gap.lean) assembles the statements. In `linear_gap`, the common tolerance $r$ can range from zero to $1/(10^7 N^4)$ for both the inner product and the **squared** norm. A positive low-gain candidate exists in every instance. A nonnegative tail always reaches $1/12$. A realizable candidate reaches that threshold exactly when the formula is satisfiable. The unsatisfiable upper bound applies to each compatible candidate, so the supremum is at most $5/N$.
* [Family](Ridge/Family.lean) gives an explicit pair for every $N=5(48+d)$ with natural $d$. The pair has the same summary, and the same bound applied to both inputs must overestimate each low-side score by a factor exceeding $N/60$. The theorem `approximation_test` states the finite implication for a factor below $N/60$ in terms of all valid upper bounds. It avoids an assumption that a hidden optimizer is attained.
* [Upper](Ridge/Upper.lean) proves the matching $1+2N$ factor by elementary inequalities for arbitrary finite real designs with row squared norms at most two, a unit sum-loss penalty, equal candidate energy and a common numerator. The comparison uses a minimizing trial for the reference column.

## Explicit candidate pools

[Screening](Ridge/Screening.lean) gives the general refit identity under the old normal equations and optimality of the auxiliary ridge fit. The proof of `exact_gain` bounds every refit and exhibits an attaining refit. For any positive penalty and any subset of rows, `no_false_discard` proves that a rejected candidate cannot win under any refit, including by an earlier index in a tie. The prefix and full auxiliary solutions may differ. This theorem assumes exact real arithmetic and the specified optimality conditions.

[Shortlist](Ridge/Shortlist.lean) covers Appendix B. The following six audit entries apply to exact real arithmetic or abstract state transitions.

* `strict_shortlist` and `firstBest.unique` preserve the original lowest index on tied gains. They assume a local winner, valid upper bounds and strict separation from all omitted candidates.
* `cutoff_iff` gives the necessary and sufficient cardinality for this strict test. It assumes an attained largest omitted bound, a top set whose bounds are at least that large, local and global winners and an adjustment no larger than its argument. Equal bounds at the threshold count. The theorem does not assume a stable ordering among tied bounds.
* `path_cutoff_iff` lifts a per-state test equivalence and equality of next states on success to any finite path. This induction uses no axioms. A concrete application must supply the same input pools and deterministic update on a common winner.
* `one_row_data` verifies the optimal old fit and the prefix minimizer for the eight-row construction. `many_decoys` constructs arbitrarily many distinct amplitudes. Each rival has a strictly larger prefix bound and loses to an explicit fit of the target even after optimizing both of its own coefficients. The Lean proof uses grouped scalar inputs. The ReLU realization is given in Section B.2.

The statements do not verify PyTorch ordering, finite precision, scheduling, elapsed time or the Python implementation of fallback. The separate theorem on upper bounds from a partial ridge fit is `prefix_bound`.

## Local recovery

Appendix C, Proposition C.1 specifies a finite sequence of deterministic updates. The state must contain all information that affects future choices, including the pool schedule. The tentative and dense selectors use the same update on a given index.

* [Repair](Ridge/Repair.lean) proves that the accepted length is bounded by the horizon (`leading_le`), that the tentative and full paths encounter the first failure together (`first_failure`) and that the checkpoint is the same (`saved_state`). Under sound passes, `suffix_replay` recovers the entire list of indices and post-states. `rechecked` allows the decision test to be enlarged by a comparison with the full winner.
* [Restore](Ridge/Restore.lean) connects both variants to the finite-pool theorem in [Shortlist](Ridge/Shortlist.lean). `ridge_recovery` requires true upper bounds, the correct local and full maximizers including ties, a subset of candidates and a strict passing test against the omitted upper bounds. It derives agreement on a pass. The dense continuation is deterministic. A size cutoff is unnecessary once these hypotheses hold.
* [Probe](Ridge/Probe.lean) checks the exact rational comparisons in Section C.2 by kernel reduction (`stale`). It uses the displayed two-row-type formula, omitting repeated zero rivals. It does not verify the general matrix reduction or the PyTorch program.

These statements do not prove that a binary64 pass is sound, that a device checkpoint is uncorrupted or that a particular policy will save time. The [measured protocol](../benchmark/gpu/RECOVERY.md) and [failure probes](../benchmark/gpu/test_repair.py) address those limitations separately.

## Numerical decisions and uncertainty

* [Dual](Ridge/Dual.lean) proves the primal–dual gap by expansion, the strong-convexity residual bound, and the finite comparison with the tie rule (Theorem 4). The fit and dual vectors are arbitrary.
* [Robust](Ridge/Robust.lean) proves the exact minimum over label boxes for fixed witnesses (Theorem 5). [Activation](Ridge/Activation.lean) extends the sufficient condition to activation errors while H and the positive penalty stay fixed.
* [Check](Ridge/Check.lean) and [BoxCheck](Ridge/BoxCheck.lean) lift executable rational tests to all real refits and perturbations. [Exact](Ridge/Exact.lean) proves completeness at zero radius given exact normal-equation witnesses for the rivals and a sufficiently good primal fit. The solver that obtains them is external.
* [Strict](Ridge/Strict.lean) proves the ratio comparison (Theorem 6) under a verified positive denominator, the two linear inequalities and a matching point. The link to fully refitted loss uses the specified normal equations and optimality assumptions. The procedure that searches for the ratio is checked separately in Python.
* [Examples](Ridge/Examples.lean) verifies rational acceptance and rejection on the two-row example. [Close](Ridge/Close.lean) proves the near-quarter stability bracket and the actual reversal by completing squares in the original loss.
* [CheckPacket](CheckPacket.lean) runs the checker on decoded data. The [packet instructions](../certificates/README.md) detail what is and is not covered. The log distinguishes Lean source elaboration, axiom reports and execution of test packets. It is not a replay by a second kernel.

## Boundaries

The formal inputs are the grouped, normalized row expressions in the manuscript. The file defines the row maps directly. Translating them to a flat rational input matrix, counting encoding bits, checking the entire matrix construction against a generic data loader, and identifying its fitted residual with the grouped expressions remain mathematical steps in the paper. The tag and label lemmas are separate checks. The free-output interior argument, rival column, complexity classes, threshold certificates in Sections 7–9, and fixed-rank algorithms are outside this development. No statement here certifies floating-point execution, benchmark timings or generalization.
