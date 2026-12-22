# When does screening cost more than scoring?

[Manuscript, Appendix A](../../output/pdf/ridge-gains.pdf#page=19) · [CPU protocol](../PROTOCOL.md) · [Data credits](../PROTOCOL.md#dataset-credits) · [Numerical certificates](../../certificates/README.md)

The [follow-up in Appendix B](SCREENING.md) adds preloaded diagnostic controls, fixed widths with whole-path restarts, and four extra split seeds per source. Its timing includes validation. [Appendix C](RECOVERY.md) measures recovery from a failed test, including a separate comparison that holds the starting fit fixed.

In these runs the prefix rule retained the same winners as full scoring and used only 25.4% of the candidate–row pairs in the cross-products. It was slower in **every GPU pair**, including when we updated the Cholesky factors incrementally. On this laptop, full scoring is the faster GPU choice if matching the reference selections matters. A strict guarantee requires a separate check.

## Recompute the table offline

From the repository root, with Python 3.10 or newer, run the following command. It needs only the standard library.

```sh
python -B benchmark/gpu/report.py
```

The [report](report.py) matches records by dataset, seed, factor policy and method. It checks all 240 method records against the corresponding [CPU checkpoints](../paths.csv), including each selected index, the final held-out MSE within an absolute tolerance of 10⁻¹⁰ and the survivor counts. It also checks the follow-up method orders, the full-path ranks, kernel hashes, probes and Table 7. It recomputes timings from stored repeats. It cannot validate a clock or regenerate the data offline.

| Device | Factor policy | Full ms | Prefix ms | Prefix/full | Faster pairs | Top 8 ms | Top 8/full | Faster pairs |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| [GPU pilot](pilot.json) | rebuild | 38.24 | 44.39 | 1.185 | 0/16 | 25.34 | 0.666 | 12/16 |
| [CPU](cpu.json) | rebuild | 206.06 | 158.12 | 0.763 | 15/16 | 120.71 | 0.560 | 16/16 |
| CPU | incremental | 165.62 | 102.90 | 0.656 | 16/16 | 71.14 | 0.401 | 16/16 |
| [GPU](cuda.json) | rebuild | 37.61 | 43.21 | 1.156 | 0/16 | 24.68 | 0.658 | 12/16 |
| GPU | incremental | 23.55 | 34.79 | 1.524 | 0/16 | 17.56 | 0.749 | 12/16 |

One pair is one dataset and one split seed. We take each method's median over four timed eight-step paths, then the median of the 16 times or of the 16 within-pair ratios. Dividing two displayed time columns need not reproduce a ratio. The same pairs recur across rows. This is one laptop and four small datasets, with overlapping samples across seeds. The CPU rebuild exception was white wine, seed 62. The four GPU losses for top eight were all on Concrete. We kept every measured run.

**Provenance.** An exploratory GPU port supplied the pilot record on 18 December 2026. It rebuilt factors, timed three methods, shuffled their order with seed 229 and checked for repeatable indices and finite final coefficients. It did not inspect factorization status. We preserved its numeric record, checked the archive hash and compared all 128 regenerated input arrays with the 16 original trial inputs. They agreed elementwise. The published [kernels](kernels.py) and [runner](run.py) implement the follow-up. They check more failure conditions and interleave six configurations. The pilot is a historical observation and is kept separate from the follow-up.

## Reproduce from the UCI archives

No observations, weights, local environments or hardware management tools are included. Follow the [source table](../PROTOCOL.md#optional-rerun) to obtain the four original archives and place them in `benchmark/data/`. The script verifies each SHA-256 before parsing. Generated arrays contain observations and should stay local. Use a fresh output directory for each run.

**Prepare and cross-check.** In an isolated Python 3.13 environment, use the same dependencies as Table 5. The input builder calls the existing split and candidate generator. The optional [QR check](qr_check.py) uses augmented least squares with NumPy, independently of the Torch Cholesky code.

```sh
python -m pip install -r benchmark/requirements.txt
python -B benchmark/gpu/prepare.py
python -B benchmark/gpu/qr_check.py
```

The QR replay matched every full and top-eight choice on the respective paths and the frozen rank of each full winner. The minimum gap to the next evaluated score was about 0.00223 for full scoring and 0.000655 within the shortlists. Maximum absolute discrepancies in final held-out MSE were below 2 × 10⁻¹³. The replay uses floating point too.

**Time a new run.** In a separate environment, install NumPy and the appropriate [PyTorch build](https://pytorch.org/get-started/locally/). The measured environment was Windows, Python 3.12.9, NumPy 2.3.3 and PyTorch 2.15.0+cu132 (CUDA 13.2). The host used a Core i9-13900HX. The GPU was an NVIDIA GeForce RTX 4060 Laptop GPU with driver 610.91. Both runs used one Torch thread and one inter-op thread. No GPU is required for the CPU command.

```sh
python -B benchmark/gpu/run.py --device cpu
python -B benchmark/gpu/report.py benchmark/rerun/cpu.json
# Optional, on a compatible idle GPU
python -B benchmark/gpu/run.py --device cuda
python -B benchmark/gpu/report.py benchmark/rerun/cuda.json
```

Use `prepare.py --data DIR --out INPUTS` for alternative paths, then pass `--inputs INPUTS` to both consumers. The runner accepts `--out FILE` and refuses to overwrite a file. Supplying files to the report summarizes the new observations without requiring the archived timings or outcomes. The default report and the project verifier always use the three published records. Timing depends on libraries, system load, power and clock settings. We did not lock frequencies or reserve the entire host.

## What is measured

* All datasets use seeds 60–63 and penalty one on the **sum** loss. Concrete, White Wine, Power Plant and Bike Sharing have 824, 3,918, 4,096 and 4,096 training rows, respectively. Training statistics standardize the inputs and target. The initial columns are a penalized constant, the inputs and 128 random ReLUs. Eight pools of 256 use generator seed 98000 plus the split seed. See [preprocessing and attribution](../PROTOCOL.md).
* Each method computes all activations, residual correlations and squared norms in binary64. Full scores every refit using one dense cross-product. Top eight takes the first eight in stable descending frozen-score order and then evaluates their refitted gains. All final maximizations give the lowest index at equal computed scores. Rebuilding computes nine full factors and, for prefix reuse, eight prefix factors. The incremental policy starts from a full factor and adds eight rows to it, updating the coefficients analytically. The prefix method also initializes a prefix factor and extends it seven times.
* Prefix reuse uses the first floor(N/8) rows, the four largest upper estimates as pilots and a heuristic allowance of 10⁻⁹ times one plus the absolute best pilot score. Pilot order within ties may vary. It keeps all other candidates whose upper estimates clear the relaxed threshold, then gathers their tails. More than 128 **additional** survivors trigger a dense tail pass. The JSON field `calls` counts survivors including pilots. A fallback processes 260 tails even if fewer candidates survive. No real-data step fell back. There were 4,242 tail evaluations, at most 98 per step. The count 26,897,492 / 105,955,328 measures candidate–row pairs entering cross-products. It omits the old feature width, activations, factor work, solves and copies.
* We warm up once per configuration and time four repeats in randomized order (Python random seed 229). Follow-up records include each zero-based position, warm-up first. Wall time spans the initial fit through the eighth refit, including selection, copies, gathers, factor updates and device waits. We [synchronize CUDA](https://docs.pytorch.org/docs/2.15/generated/torch.cuda.synchronize.html) before starting and before stopping the clock. [Finding live indices](https://docs.pytorch.org/docs/2.15/generated/torch.nonzero.html) also synchronizes inside the timed GPU loop. Its cost has not been measured separately. Input construction, host-to-device staging, final validation, held-out prediction, ranks and probes are outside the timer.
* The follow-up checks [Cholesky status](https://docs.pytorch.org/docs/2.15/generated/torch.linalg.cholesky_ex.html), positive finite computed denominators, clamped bounds and update pivots, finite final fits, and repeatability of selections and survivor counts. Failure aborts that run. The recorded follow-up completed all 16 pairs on each device. CUDA peak allocated tensor memory was 39.18 MiB in the follow-up and 39.61 MiB in the pilot. These figures exclude context and allocator overhead.

## Failures and interpretation

The shortcut matched 56/128 indices when both methods followed their own choices. On the **same** full-scoring states, only 69/128 winners fell in the frozen top eight. The worst frozen rank was 68. The fixed-step shortcut had lower final held-out MSE in 5 pairs, higher in 9 and equal within 10⁻¹² in 2. Table 5 uses different CPU software, compares with the faster of full and blocked scoring, and includes an equal-time checkpoint analysis. Table 7 gives no equal-time GPU prediction result.

A synthetic test with 256 duplicates exercised dense fallback and selected index 0. In a second test, the labels are (2, 1), the old column is a penalized constant, and the pool has 255 copies of (1, 0) with (1, 2⁻⁵⁵) at zero-based index 1. On both devices, full and prefix scoring chose index 0. Exact fractions favor index 1. See [Section 15's certificate](../../lean/Ridge/Close.lean) for the underlying two-column comparison. The Lean proofs do not verify these timing kernels. No claim of general training acceleration, certified floating-point selection or priority for forward ridge selection is made.
