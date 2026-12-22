# Fixed shortlists, restarts and GPU synchronization

[Appendix B](../../output/pdf/ridge-gains.pdf#page=20) · [Lean proof](../../lean/Ridge/Shortlist.lean) · [Offline check](screen_report.py) · [Previous experiment](README.md) · [UCI credits and transformations](../PROTOCOL.md#dataset-credits)

The winner can be easy to guess and expensive to verify. At the seventh step on White Wine, seed 62, the winner ranked **second** by the upper bound, yet the strict test needed **98** candidates to exclude the rest. In the experiment, even a replay supplied with the correct survivor lists lost to full scoring on all 16 splits under each factor policy.

The [follow-up in Appendix C](RECOVERY.md) compares whole-path restarts with retaining the accepted prefix, rescoring rejected steps and switching to dense selection on the first rejection.

## Table 8

From the repository root with Python 3.10 or newer, run `python -B benchmark/gpu/screen_report.py`. It uses only the standard library and does not need data archives or a GPU.

| Method | Rebuild ms | Ratio | Wins | Retries | Incremental ms | Ratio | Wins | Retries |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Full | 38.982 | 1.000 | 0 | 0 | 23.840 | 1.000 | 0 | 0 |
| Dynamic | 43.844 | 1.147 | 0 | 0 | 32.550 | 1.384 | 0 | 0 |
| Replay + sync | 42.649 | 1.111 | 0 | 0 | 31.666 | 1.361 | 0 | 0 |
| Replay | 41.396 | 1.067 | 0 | 0 | 30.004 | 1.257 | 0 | 0 |
| Width 32 | 75.274 | 1.944 | 3 | 9 | 47.586 | 2.002 | 0 | 9 |
| Width 64 | 38.546 | 1.504 | 6 | 6 | 26.389 | 1.893 | 1 | 6 |
| Width 128 | 41.280 | 1.063 | 0 | 0 | 25.082 | 1.053 | 4 | 0 |

Each time is the median over 16 splits of the within-split median of six timed eight-step paths. Each ratio uses the two times **within the same split and policy** before taking the median. Wins count splits faster than full scoring. Retries count splits with any whole-path restart. Within each split, the decision to restart was the same on all six repeats. These are repeated measurements on the same four UCI sources and shared pools. They support no claim about equal-time prediction or other hardware.

**Reversals.** With rebuilding, width 64 had a slightly smaller median time than full scoring but won only on Power Plant (all four seeds) and Bike Sharing (62, 63). The ratio of the two displayed medians mixes inputs of different sizes. Width 32 won on Power Plant (61–63). With incremental updates, width 64 won only on Bike Sharing (62). Width 128 won on Bike Sharing (62, 63) and White Wine (60, 61). Three of these four wins saved less than 1%. None of the incremental width-128 wins held in all six paired repeats. Short timings on a shared host are sensitive to load.

## What the controls mean

* **Full** scores every candidate. **Dynamic** computes all activations, uses the first floor(N/8) rows for the denominator bound, evaluates four pilots and finds other survivors with [torch.nonzero](https://docs.pytorch.org/docs/2.15/generated/torch.nonzero.html). More than 128 additional survivors cause a dense tail pass at that step. This step-level branch never fired on these inputs.
* **Replay** (`oracle`) uses eight lists of survivor indices recorded on an earlier dynamic pass. It retains the prefix computation, pilots, masking and remaining arithmetic. Each new mask is compared with its recorded counterpart after timing. List construction and comparisons are excluded. These lists depend on the specific input, current fit and previous choices. Neither replay is available for a new path without doing the work to obtain the lists.
* **Replay + sync** (`forced`) uses the same preloaded lists and adds a [device synchronization](https://docs.pytorch.org/docs/2.15/generated/torch.cuda.synchronize.html) at each collection point. The median paired increase was 1.160 ms for rebuilding and 2.184 ms for incremental updates. It was positive in 15 and 14 splits respectively. This measures the effect of adding waits to replay, including scheduling and overlap. It does not measure an isolated cost of `nonzero`. The dynamic operator also finds indices and produces variable-size results. See [NVIDIA's synchronization notes](https://docs.nvidia.com/dl-cuda-graph/latest/torch-cuda-graph/sync-free-code.html).
* **Fixed width** takes the top k+1 upper estimates using [torch.topk](https://docs.pytorch.org/docs/2.15/generated/torch.topk.html). The width is fixed, the identities are data dependent. The first k get refitted scores. The next upper estimate B bounds every omitted candidate in exact arithmetic. If L is the best evaluated score, the program stores L − 10⁻⁹(1 + |L|) − B. It checks all eight margins together. A nonpositive or invalid margin or a detected arithmetic failure discards the tentative path and triggers a full eight-step run from the initial state. A failed full run aborts. Tied upper estimates may be returned in any order. Evaluated gains are scattered back to original positions before argmax, favoring earlier tied indices.

## What is guaranteed

For true bounds and exact gains, strict exclusion preserves the winning index. Proposition B.1 identifies how large the shortlist must be **for this test**. Count every bound at least as large as the adjusted full winner's gain. Ties at the threshold count. Under identical deterministic updates the maximum count along the full trajectory governs whole-path acceptance. This is a direct application of threshold stopping, related to [Fagin, Lotem and Naor](https://arxiv.org/abs/cs/0204046). Their sorted-list aggregation model differs from our ridge calculation. We make no priority claim for the stopping principle.

The [formalization](../../lean/README.md#explicit-candidate-pools) proves the abstract cutoff and a counterexample for unrestricted ReLU weights. Arbitrarily many distinct rivals can outrank a unique winner by upper bound. A successful top-eight guess in the data gives no universal guarantee. The timed binary64 code has no uniform rounding bound. The original close-score probe still fails for both full and dynamic scoring. It does not test the three fixed widths. Use the [independent certificate](../../certificates/README.md) for decisions requiring a rigorous check.

## Independent checks

The [QR script](boundaries.py) recomputes gains using residuals against the augmented design with a penalty identity. It reconstructs prefix bounds the same way, without Cholesky or subtraction of two squared norms. It compares all 255 proper widths with the count from Proposition B.1 at each of 256 full-scoring states. All 65,280 comparisons agreed. The smallest absolute computed margin exceeded 0.00027. This is a numerical consistency check.

| Split seeds | Worst rank by prefix bound | Largest required width | Frozen top-eight hits | States failing at 8 / 32 / 64 / 128 | Paths failing at 8 / 32 / 64 / 128 |
|---|---:|---:|---:|---|---|
| 60–63 | 8 | 98 | 69/128 | 117 / 47 / 16 / 0 | 16 / 9 / 6 / 0 |
| 70–73 | 4 | 92 | 62/128 | 120 / 52 / 25 / 0 | 16 / 10 / 6 / 0 |

The second row uses four additional split seeds per source, chosen after examining the first row. It is an untimed check on the same datasets. Each rank is measured at a full-scoring state, with stable ordering for ties in the QR diagnostic. Frozen scores ignore refitting during ranking. The top eight by prefix bound contained the winner at every recorded state. For the timed seeds, width 32 restarted on all Wine and Bike splits and Power Plant seed 60. Width 64 restarted on all Wine splits and Bike seeds 60 and 61. The patterns held under both factor policies.

## Records and timing boundaries

* [screen.json](screen.json) is the original six-repeat GPU record of 20 December 2026 using [the Table 7 kernels](kernels.py) at [860eeb2](https://github.com/Myles-Li/ridge-gains/tree/860eeb25a2352b3a024f332ab56c9f3bdfacab82). All 224 method records contain final winners for eight steps, last-repeat MSE, randomized positions, fallback flags and outer and inner durations. The original runner checked indices on every pass and mask equality on both replays. It saved the final path only once per method and split. It did not save the tentative indices or the reason for restart.
* [validation.json](validation.json) is a separate one-repeat GPU run of the public [runner](screen.py) and [selectors](variants.py) after warm-up. The portable code spells out the variants directly, adds finite-margin checking and records tentative choices, margins and failure reasons outside the clock. Its times are excluded from Table 8. All 768 provisional indices agreed with full scoring and all 768 margin signs agreed with QR. There were no detected arithmetic failures. Both GPU records matched the stored Table 7 full paths and final MSE values. This does not reconstruct unlogged tentative paths in the original experiment. Timing varied. For example, the incremental width-128 ratio was 1.730 on the single repeat versus 1.053 on the six-repeat comparison. Treat the single repeat as a trace check only.
* [boundaries.json](boundaries.json) records the independent QR calculation, with no observations or weights. Its input archive digests agree with both timing files. The offline reporter verifies stored summaries, ordering, kernel hashes, the archived input digests across runs and the corresponding decisions. Regenerate from the source archives to check the underlying matrix calculations.

The experiment used the [Table 7 inputs and GPU environment](README.md#reproduce-from-the-uci-archives), PyTorch 2.15.0+cu132 on a GeForce RTX 4060 Laptop GPU, one Torch thread and binary64. Peak allocated CUDA tensor memory was about 40.16 MiB. Case order and within-case method order use one Python random generator seeded with 5309. Each case records lists, runs one shuffled warm-up per method, then six shuffled repeats. The outer `ms` clock synchronizes CUDA at both ends and includes the initial fit, eight selections and updates, copies, checks, index transfer, margin decision and any restart. The `inner` clock excludes validation and records only the final full pass on restart. It is unsuitable for charging total work. Table 7 uses the inner clock. No data loading, host-to-device input staging, list recording, diagnostic comparisons or held-out prediction is charged.

## Optional reruns

For [three synthetic PyTorch tests](test_screen.py) on the CPU, run `python -B benchmark/gpu/test_screen.py -v` in the Torch environment. Each test uses both factor policies and widths 32, 64 and 128. A 256-column instance of Section B.2 excludes the winner on the tentative pass, then selects it after restart. A zero target tests earliest-index ties. On the Section 15 near tie, full binary64 scoring after restart still returns the wrong index in the recorded environment.

Follow [Table 7 preparation](README.md#reproduce-from-the-uci-archives) once. The first two commands use the preparation environment with the four original archives under `benchmark/data`. Use the GPU environment for the last two. Run from the repository root.

```sh
python -B benchmark/gpu/boundaries.py
python -B benchmark/gpu/screen_report.py --qr benchmark/rerun/boundaries.json
python -B benchmark/gpu/screen.py
python -B benchmark/gpu/screen_report.py --run benchmark/rerun/screen.json
```

Use `--inputs DIR` and `--out FILE` for alternate locations, plus `--data DIR` for the QR script. Output files must be new. For the shorter diagnostic use `screen.py --reps 1`. The sampled data, inputs, hardware and software may affect repeatability. A different BLAS implementation can change bytes in generated input files. The default report checks the archived input digests. A fresh run is compared with the original full winners and a 10⁻¹⁰ absolute MSE tolerance. Keep generated input files local.
