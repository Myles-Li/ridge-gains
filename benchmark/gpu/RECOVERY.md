# Local recovery after a shortlist rejection

[Appendix C](../../output/pdf/ridge-gains.pdf#page=22) · [Python implementation](repair.py) · [Lean proof](../../lean/Ridge/Restore.lean) · [Results checker](recovery_report.py) · [Dataset credits](../PROTOCOL.md#dataset-credits)

At width 96 the seventh choice on White Wine (seed 62) failed the strict screening test. Keeping the first six selections cut elapsed time by about one third relative to starting again at the initial fit. Direct full scoring was still faster. This is a deliberately selected late failure. At the primary width of 64 half the failures occurred before even one choice could be kept.

## Reproduce Table 9

Run from the repository root with Python 3.10 or newer. No GPU, external packages, observations or weights are needed to check the records.

```sh
python -B benchmark/gpu/recovery_report.py
python -B benchmark/gpu/recovery_report.py --details
```

The checker verifies the exact [three-step example](recovery_example.py), script digests, order randomization, index sequences, margin signs against the [QR record](boundaries.json), restart locations, numerical discrepancies and table entries. It checks the recorded summaries of repeated decisions. Recomputing the matrices and measuring time again require the optional reruns below.

## What exactly was compared?

All five methods get the same initial design, responses and eight pools of 256 known ReLU candidates. The fixed-width rule and its adjustment are those of [Appendix B](SCREENING.md). The full pool and its original indices are always available. These runs do not solve the hidden-weight inference problem.

* **Full** uses the previous dense [runner](kernels.py) from the outset.
* **Whole** uses the previous fixed-width selector, one end-of-path margin decision and a cold dense restart on any rejection. The branch in [repair.timed](repair.py) omits the optional trace export, which was also outside the Table 8 clock.
* **Suffix** retains the input state of each selection until the end. It transfers the margins together and rolls back to the first failed step. An initial rejection still allows reuse of the starting fit. No intermediate factor has to be reconstructed. It is retained in device memory.
* **Recheck** uses the same checkpoints. It scores the full pool at each rejected position against that position's saved input, then transfers all index comparisons together. It discards every decision from the first disagreement, including later successful checks. On a disagreement it scores that position again as part of dense suffix replay. This conservative implementation charges both evaluations.
* **Online** reads each margin immediately. On the first failure it reuses that step's activations and selects from the full pool there and for every later step. It never speculates past a detected rejection. It can pay up to eight waits even on a path with no failure.

Inputs and saved tensors are treated as immutable. At a common index the next design, factor, coefficient vector and residual depend only on the common input state and the fixed update policy. The prefix factor is not needed during dense replay. Saving references is possible because the implementation allocates fresh states. In-place updates or a changed pool would invalidate this argument. For externally invalidated speculative state, call `recover(..., trusted=False)` with intact initial inputs. This forces a fresh dense run. A detected arithmetic failure, nonfinite margin or invalid restored tensor also drops speculative state. A failed cold run propagates the error. Standard checks catch invalid pivots, factorization flags and nonfinite final fits. These checks cannot detect arbitrary silent corruption. A CUDA runtime failure is not treated as recoverable.

[Proposition C.1 in Lean](../../lean/README.md#local-recovery) assumes sound passes and identical deterministic updates. The timed binary64 margin is heuristic. In particular, the [near-tie probe](test_repair.py) can still return index zero when the exact winner is one. See the separate [rational checker](../../certificates/README.md).

## When did recovery help?

The primary width was 64. We also examined frequent rejection (32), an isolated late rejection (96) and no rejection (128), using previous cutoff information. These are diagnostics on reused inputs. Each entry below gives the median time ratio to Whole on the indicated subset, then the ratio to Full in parentheses. Both ratios use per-split medians. The six retries are a subset identified **after** running the test. A new input does not tell us in advance which group it belongs to.

| Factor update | Width 64 subset | Suffix | Recheck | Online |
|---|---|---:|---:|---:|
| Rebuild | 6 retries | 0.944 (1.887) | 0.583 (1.157) | 0.532 (1.059) |
| Rebuild | 10 passes | 0.997 (0.972) | 1.000 (0.971) | 1.040 (1.025) |
| Incremental | 6 retries | 0.930 (2.044) | 0.676 (1.506) | 0.515 (1.132) |
| Incremental | 10 passes | 0.996 (1.273) | 1.000 (1.266) | 1.129 (1.356) |

On the six retries none of these three methods beat Full on **any** paired repeat under either policy. On the other ten, Suffix and Recheck beat Full by split median on all four Power Plant splits and Bike Sharing seeds 62 and 63 with rebuilt factors. Neither won a split with incremental updates. For each method and policy, dropping any one dataset still left the overall width-64 median ratio to Full above one.

**Isolating the value of the prefix.** Comparing Suffix with Whole also changes the initial fit, validation and waits. In a follow-up [location control](location.py) both arms saved checkpoints, copied the same margins and reused the initial factor. A scoped diagnostic in a single-threaded process sends the first failed test to position one in the control arm by replacing the first margin with the minimum whenever any margin failed. Both arms compute that minimum. Only the restart location changes. At width 64 the three early failures do identical work in both arms. Small differences in these rows illustrate timing variability.

| Input and width | First rejection | Rebuild, initial → suffix (ms) | Incremental, initial → suffix (ms) |
|---|---:|---:|---:|
| White Wine 60, 64 | 2 | 74.645 → 70.171 | 48.152 → 47.057 |
| Bike Sharing 61, 64 | 4 | 77.130 → 63.709 | 46.739 → 39.508 |
| Bike Sharing 60, 64 | 5 | 76.992 → 58.245 | 47.657 → 38.891 |
| White Wine 62, 96 | 7 | 75.519 → 49.217 | 51.057 → 34.008 |

The first three rows give median ratios of 0.826 and 0.845. White Wine seeds 61–63 at width 64 fail at the first step (1.002 and 0.975). The ten passes give 0.996 and 0.990. The last row was chosen after seeing the rejection pattern. At width 96 in the main experiment, Suffix took 49.962 versus 38.509 ms for Full with rebuilt factors, and 35.612 versus 24.518 ms with incremental factors. Separate experiments should not be spliced into one timing comparison.

## Audit and timing boundaries

* [Main run](recovery.json) from [recovery_run.py], 22 December 2026. PyTorch 2.15.0+cu132, CUDA 13.2, GeForce RTX 4060 Laptop GPU, driver 610.91, Windows, Python 3.12.9 and NumPy 2.3.3. Binary64 with one Torch thread and one inter-op thread. The 16 splits use seeds 60–63 on four UCI sources. Random generator 122264 shuffles split-policy pairs, widths and one warm-up per method. For each block we followed each of four shuffled orders by its reverse. Thus every method has mean position three out of five. The 5,120 timed paths are repeated measurements on 16 splits.
* The device is synchronized at both ends of each wall-clock measurement. Counts include the starting fit, candidate activations, selection, out-of-place updates, checkpoint retention, checks, restoring the factor if needed, dense re-evaluations, restarts and returning indices to the host. Methods retain their own internal waits. Data preparation, device staging, timing instrumentation setup, held-out prediction, diagnostics and comparison with stored answers are outside the clock. Unrelated GPU benchmarks were serialized. Host load and device clocks were not fixed. Peak increases in allocated tensor bytes during width-64 warm-ups were 29.9, 30.1, 62.5, 63.0 and 34.4 MiB in method order. This is not total device consumption.
* The runner compared every final index sequence and held-out MSE with the prior dense path after each run. It saves each method's final path and MSE once, all positions and times, the retained length (`cut`), extra full comparisons and cold-failure flag. No unexpected cold recovery occurred. The untimed diagnostic repeats the three new methods and stores the deferred margins and choices. It compares each resulting post-state against an independently truncated dense run, using a freshly factored full Gram matrix for the factor comparison. Across 3,072 post-states the largest absolute difference was below 3.79 × 10⁻¹² for the factor and zero for design, coefficients and residual. This is a consistency check on this device, not a floating-point proof.
* [Stress run](stress.json) from [recovery_stress.py](recovery_stress.py) uses widths one and four on the same splits to force real mistakes. Per policy 14 and four tentative paths respectively changed a winner. The checker compares the first actual mismatch with the rank on the reference QR path. After the first change a later tentative state need not be a reference state. All 192 repaired paths agreed with the dense indices and final coefficients. These cases are excluded from the timing table.
* [Location run](location.json) used seed 2264 with eight paired timings per split, after warm-up. It covers every width-64 split plus the selected width-96 case under each update policy. No results are pooled across the three records. These trials concern the cost of making the same eight selections. Equal-time prediction quality was not tested.

## Relation to prior work

Verifying predictions and re-executing dependent computations is a standard idea in [value speculation](https://liberty.princeton.edu/Publications/pldi10_specpl.pdf#page=2). [Stern, Shazeer and Uszkoreit, Section 3](https://arxiv.org/abs/1811.03115) keep the longest verified prefix in blockwise greedy decoding. We use the same logical principle. [Greedy RLS](https://staff.cs.utu.fi/~aatapa/publications/inpPaAiSa10b.full.pdf) updates fits for forward selection using leave-one-out validation. Here the objective is the penalized training gain, and the unresolved decisions come from a bound on that gain. The contribution is the connection to the finite shortlist rule, the explicit failure example and the measured trade-off between saved states, synchronization and dense recomputation. We make no priority claim for rollback itself.

## Optional reruns

Prepare the original archives and tensors with the [Table 7 instructions](README.md#reproduce-from-the-uci-archives). Use the same Torch environment for these commands. The first test also works without a GPU. Run the three experiments separately. They require CUDA and new output files.

```sh
python -B benchmark/gpu/test_repair.py -v
python -B benchmark/gpu/test_repair.py --cuda -v
python -B benchmark/gpu/recovery_run.py
python -B benchmark/gpu/recovery_stress.py
python -B benchmark/gpu/location.py
python -B benchmark/gpu/recovery_report.py --run benchmark/rerun/recovery.json --stress benchmark/rerun/stress.json --location benchmark/rerun/location.json --details
```

Each runner takes `--inputs DIR` and `--out FILE`. The main timing command accepts a positive even `--reps` count. The report checks fresh runs against the stored winner paths and the 10⁻¹⁰ MSE tolerance. It prints new timing ratios without requiring a match to the archived times. Input digests are checked for the archived records. Fresh input files can differ in bytes across numerical libraries. A changed winner, a different margin decision, a state discrepancy of 10⁻⁸ or larger or an inconsistent repeated result requires investigation. Keep generated inputs local.
