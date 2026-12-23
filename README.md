# Exact Screening and Approximation Limits for Ridge Gains from Partial ReLU Activations

[Research manuscript (PDF)](output/pdf/ridge-gains.pdf) · [Lean proofs](lean/README.md) · [LaTeX source](paper.tex) · [Build the PDF](REPRODUCING.md#build-and-inspect-the-pdf) · [Reproduction instructions](REPRODUCING.md) · [Benchmark protocol](benchmark/PROTOCOL.md)

Suppose you can add one neuron to a model and then adjust all its output weights. A neuron that looks best with the old weights fixed can lose after that adjustment. Can you rule out poor choices early and still pick the same winner as a full search?

This project separates what can be inferred when a neuron's weights are hidden from what can be computed when they are known. It gives a worst-case bound for the first problem, a screening rule for the second and a way to check a proposed winner with exact arithmetic.

**Preprint v1.3.1.** The [26-page paper](output/pdf/ridge-gains.pdf) retains the proofs, measurements and three appendices from [v1.3.0](https://github.com/Myles-Li/ridge-gains/releases/tag/v1.3.0). The new edition uses the JMLR preprint layout. The offline checks now compare the experimental records directly with the LaTeX tables. The [Lean package](lean/README.md) remains at 1.3.0.

## Can we keep the work done before a failed test?

[Recovery study](benchmark/gpu/RECOVERY.md) · [Implementation](benchmark/gpu/repair.py) · [Proposition C.1](lean/Ridge/Restore.lean) · [Offline check](benchmark/gpu/recovery_report.py)

Suppose a shortlist is good enough for the first six choices and fails at the seventh. Saving the sixth fit lets us recompute just two steps. If a full comparison confirms the seventh choice, even that rollback may be unnecessary. If it changes the winner, keeping the old eighth choice can be wrong. Appendix C gives an explicit example and a Lean proof of the recovery rule under sound tests and deterministic updates.

With 64 candidates retained out of 256, the test rejected six of 16 paths on one GPU. Checking after every step roughly halved the time of those six paths compared with restarting from scratch after eight steps. On the ten paths that passed, the extra checks cost time. Across all 16 splits, **direct full scoring still had the better paired median** under both factor policies. The [matched controls](benchmark/gpu/RECOVERY.md#when-did-recovery-help) include the cost of saved tensors, waits and recomputation.

## How many candidates do we have to keep?

[20 December 2026 study](benchmark/gpu/SCREENING.md) · [Cutoff and counterexample in Lean](lean/Ridge/Shortlist.lean) · [Offline check](benchmark/gpu/screen_report.py)

On one White Wine step, the winning neuron ranked **second** by its upper bound. Yet 98 of 256 bounds were high enough to challenge the winning score after the numerical allowance. The first eight included the winner. The exclusion test still had to reject that list.

Appendix B gives the exact width required by this strict test under real arithmetic. It also constructs eight observations on which any number of other candidates can rank above the unique winner. Across the 16 original splits of four datasets and 16 additional splits of the same sources, the top eight by **prefix bound** included the full-scoring winner in all 256 comparisons. The simpler **frozen score** included it in 131 of 256. Neither ranking alone is a guarantee.

On a GeForce RTX 4060 Laptop GPU, even supplying the dynamic method with previously recorded survivor lists left it slower than full scoring in every pair. Replay is a diagnostic. The implementable fixed-width variants sometimes won, but a single failed margin triggered an eight-step restart. The [paired timings](benchmark/gpu/SCREENING.md#table-8) include that cost.

## Does less arithmetic save time?

[18 December 2026 study](benchmark/gpu/README.md) · [Table 7 and raw timings](benchmark/gpu/README.md#recompute-the-table-offline) · [Recompute without a GPU](benchmark/gpu/report.py)

On four UCI datasets, the prefix rule matched full scoring in **128 of 128 steps** while using 25.4% of the candidate–row pairs in one matrix product. It still took longer in **all 16 GPU comparisons** under each update policy. The matched PyTorch experiment used one laptop, identical candidate pools and eight steps per run.

| How the ridge fit was updated | CPU time ratio | GPU time ratio |
|---|---:|---:|
| Rebuild at each step | 0.763 | 1.156 |
| Extend the previous factor | 0.656 | 1.524 |

Each number is the median of 16 paired ratios of prefix time to full time. Values below one favor screening. On this GPU, full scoring was faster. On the original splits, keeping only the eight best frozen scores was often faster still, but excluded the winner in 59 of 128 comparisons at the same model state. In a separate near-tie test, full and prefix scoring chose the same **wrong** index. The independent certificate below can check such decisions rigorously.

## Verified decisions

[Run the numerical checker](certificates/README.md) · [Soundness proof](lean/Ridge/BoxCheck.lean) · [Stability example](lean/Ridge/Close.lean) · [v1.0.0](https://github.com/Myles-Li/ridge-gains/tree/v1.0.0)

A tiny difference in scores need not make a decision sensitive to labels. With a penalized constant, labels $(2,1)$ and penalty one, the columns $(1,0)$ and $(1,2^{-55})$ have gains that round to the same binary64 value. The second column wins even if **each label changes by up to $1/4-10^{-16}$**. At the shift $(1/4,-1/4)$ the first column strictly wins. Lean checks both comparisons directly against all refits.

Sections 12–15 of the manuscript give a rational certificate for a proposed winner, joint label and activation error bounds, and a second test for strict leadership under label changes. For a quick check with Python 3.10 or newer, run

```sh
python -B certificates/example.py
python -B certificates/stability.py
```

On 16 small one-step UCI trials the checker certified every index with the measured activation errors and a simultaneous label allowance of $2^{-20}$. The reference selector took a median 30.77 ms versus 0.73 ms for direct floating-point refits. The original Table 5 timings below still describe the heuristic benchmark. The checker is a separate implementation.

## Try the three-row example

Run [demo.py](demo.py) with Python 3.10 or newer. It uses exact fractions and the standard library.

```sh
python -B demo.py
```

The example supplies all three ReLU weight vectors. Candidate C sets the score to beat at 0.634. For each challenger, the script uses the residual inner product on all three rows and fits the denominator on only the first two. Dropping a nonnegative term from that fit gives an upper bound on the gain.

| Candidate | Upper bound | Decision | Gain in the independent full check |
|---|---:|---|---:|
| A | 0.600 | Skip the full refit | 0.571 |
| B | 0.701 | Refit and replace C | 0.662 |

The script checks the decision by solving every two-coefficient fit. This tiny example illustrates correctness. It is too small to measure speed.

## Two different questions

* **Hidden weights, Sections 2–10.** Given the input rows, a few outputs, a residual inner product and a squared norm, could *any* compatible ReLU beat the incumbent? The manuscript gives a worst-case linear gap for a safe upper estimate and proves NP-completeness for exact threshold tests, with polynomial-time cases under fixed-rank restrictions. The gap uses a fixed penalty on the sum of squared errors. Its scaling changes under a fixed penalty on the mean loss.
* **Known weights, Section 11.** Which member of a specified pool wins? A prefix bound lets us skip some products with old features. The benchmark still computes all candidate activations. The hardness result for hidden parameters places no lower bound on this procedure.

In the original single-threaded NumPy/SciPy study (Table 5), the median eight-step time ratio for prefix reuse was 0.730 against the faster of full-batch and blocked scoring and 1.408 against a shortcut that refits the top eight frozen scores. In equal-time comparisons with that shortcut it won 7 pairs and lost 9 on held-out error. The floating-point benchmark uses a heuristic margin. These data do not establish a general training speedup.

## Lean proofs

> *I need someone to Lean on*

The [main theorem](lean/Ridge/Gap.lean) gives a gain of at least $1/12$ on the satisfiable side. On the unsatisfiable side **every** compatible real weight vector has gain below $5/N$. Both sides have a feasible positive-gain candidate. The proof includes the prescribed small absolute errors in the two summaries.

| Question | Lean declaration |
|---|---|
| Can a change in the clause rows alone force a linear gap? | [`Ridge.Family.explicit_gap`](lean/Ridge/Family.lean) |
| What would a sufficiently tight one-sided estimate decide? | [`Ridge.approximation_test`](lean/Ridge/Family.lean) |
| How large can the factor be with exact summaries and bounded row norms? | [`Ridge.Screen.linear_upper`](lean/Ridge/Upper.lean) |
| When is a fixed shortlist wide enough for strict exclusion? | [`Ridge.Screen.cutoff_iff`](lean/Ridge/Shortlist.lean) |
| When may we keep a prefix after a rejected test? | [`Ridge.Repair.ridge_recovery`](lean/Ridge/Restore.lean) |
| Can the unique winner rank last by upper bound? | [`Ridge.Screen.many_decoys`](lean/Ridge/Shortlist.lean) |
| Can the prefix rule discard a winning refit or an earlier tie? | [`Ridge.Screen.no_false_discard`](lean/Ridge/Screening.lean) |

The [formalization notes](lean/README.md) record assumptions, scope and replay instructions. The gap proof starts from the normalized ReLU rows of Table 3. The numerical certificates apply to explicitly supplied finite pools. The paper's bit-complexity arguments, including NP-completeness, remain outside the formalization.

## Check the computational evidence

With Python 3.13 in an isolated environment, install the check dependency and run the offline tests.

```sh
python -m pip install -r requirements-checks.txt
python -B -X utf8 verify.py
```

The checks replay exact examples, symbolic identities, finite reductions and the recorded CPU and GPU measurements. No CUDA installation or raw data is needed. The [expected output](verification/run-log.txt) is included. The manuscript is a research draft without external peer review. See [REPRODUCING.md](REPRODUCING.md) for coverage and limits.

Raw datasets are excluded. The [protocol](benchmark/PROTOCOL.md) gives attribution, source links, transformations and archive hashes. The manuscript lists related work, contributions and the use of generative AI.

## Licensing

Original Python programs and Lean proof sources use the [MIT License](LICENSE). The original manuscript, documentation text, figures, charts and tables use [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Credit the title and version, link the project and license, and note changes.

See [Licensing and attribution](LICENSING.md) for a suggested citation, the treatment of experimental records and synthetic examples, and third-party exceptions. The [dataset credits](benchmark/PROTOCOL.md#dataset-credits) remain separate.
