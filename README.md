# Exact Screening and Approximation Limits for Ridge Gains from Partial ReLU Activations

[Research manuscript (PDF)](output/pdf/ridge-gains.pdf) · [Lean proofs](lean/README.md) · [Typst source](ridge-gains.typ) · [Reproduction instructions](REPRODUCING.md) · [Benchmark protocol](benchmark/PROTOCOL.md)

When a ridge model adds a feature and refits all output coefficients, two candidates with the same frozen score can end up on opposite sides of a competitor. Which candidates can we safely discard before a full comparison?

## Verified decisions in v1.1.0

[Run the numerical checker](certificates/README.md) · [Soundness proof](lean/Ridge/BoxCheck.lean) · [Stability example](lean/Ridge/Close.lean) · [v1.0.0](https://github.com/Myles-Li/ridge-gains/tree/v1.0.0)

A tiny difference in scores need not make a decision sensitive to labels. With a penalized constant, labels $(2,1)$ and penalty one, the columns $(1,0)$ and $(1,2^{-55})$ have gains that round to the same binary64 value. The second column wins even if **each label changes by up to $1/4-10^{-16}$**. At the shift $(1/4,-1/4)$ the first column strictly wins. Lean checks both comparisons directly against all refits.

Sections 12–15 of the 18-page manuscript give a rational certificate for a proposed winner, joint label and activation error bounds, and a second test for strict leadership under label changes. For a quick check with Python 3.10 or newer, run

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

Across 16 paired runs on four datasets, prefix reuse agreed with full-batch selection in 128 of 128 steps. Its median eight-step time ratio was 0.730 against the faster exact baseline and 1.408 against a shortcut that refits the top eight frozen scores. In equal-time comparisons with that shortcut it won 7 pairs and lost 9 on held-out error. The floating-point benchmark uses a heuristic margin. These data do not establish a general training speedup.

## Lean proofs

> *I need someone to Lean on*

The [main theorem](lean/Ridge/Gap.lean) gives a gain of at least $1/12$ on the satisfiable side. On the unsatisfiable side **every** compatible real weight vector has gain below $5/N$. Both sides have a feasible positive-gain candidate. The proof includes the prescribed small absolute errors in the two summaries.

| Question | Lean declaration |
|---|---|
| Can a change in the clause rows alone force a linear gap? | [`Ridge.Family.explicit_gap`](lean/Ridge/Family.lean) |
| What would a sufficiently tight one-sided estimate decide? | [`Ridge.approximation_test`](lean/Ridge/Family.lean) |
| How large can the factor be with exact summaries and bounded row norms? | [`Ridge.Screen.linear_upper`](lean/Ridge/Upper.lean) |
| Can the prefix rule discard a winning refit or an earlier tie? | [`Ridge.Screen.no_false_discard`](lean/Ridge/Screening.lean) |

The [formalization notes](lean/README.md) record assumptions, scope and replay instructions. The gap proof starts from the normalized ReLU rows of Table 3. The numerical certificates apply to explicitly supplied finite pools. The paper's bit-complexity arguments, including NP-completeness, remain outside the formalization.

## Check the computational evidence

With Python 3.13 in an isolated environment, install the check dependency and run the offline tests.

```sh
python -m pip install -r requirements-checks.txt
python -B -X utf8 verify.py
```

The checks replay exact examples, symbolic identities, finite reductions and recorded measurements. The [expected output](verification/run-log.txt) is included. The manuscript is a research draft without external peer review. See [REPRODUCING.md](REPRODUCING.md) for coverage and limits.

Raw datasets are excluded. The [protocol](benchmark/PROTOCOL.md) gives attribution, source links, transformations and archive hashes. The manuscript lists related work, contributions and the use of generative AI.

## Licensing

Original Python programs and Lean proof sources use the [MIT License](LICENSE). The original manuscript, documentation text, figures, charts and tables use [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Credit the title and version, link the project and license, and note changes.

See [Licensing and attribution](LICENSING.md) for a suggested citation, the treatment of experimental records and synthetic examples, and third-party exceptions. The [dataset credits](benchmark/PROTOCOL.md#dataset-credits) remain separate.
