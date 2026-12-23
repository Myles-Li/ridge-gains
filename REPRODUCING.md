# Exact Screening and Approximation Limits for Ridge Gains from Partial ReLU Activations

[Manuscript](output/pdf/ridge-gains.pdf) · [Editable LaTeX source](paper.tex) · [Verification log](verification/run-log.txt) · [Archived checkpoints](benchmark/paths.csv) · [Licenses and credits](LICENSING.md)

Preprint v1.3.1, typeset on 23 December 2026 from the [22 December edition](https://github.com/Myles-Li/ridge-gains/tree/v1.3.0). The [v1.1.0 snapshot](https://github.com/Myles-Li/ridge-gains/tree/v1.1.0) predates the matched CPU and GPU comparison. The [18 December snapshot](https://github.com/Myles-Li/ridge-gains/tree/860eeb25a2352b3a024f332ab56c9f3bdfacab82) covers Appendix A. The [20 December snapshot](https://github.com/Myles-Li/ridge-gains/tree/0ece4fafa2d08696537584fadf1641ccaade6dd0) adds Appendix B. Lean package 1.3.0 includes the recovery results in Appendix C. The [Lean project](lean/README.md) has a separate replay command and a [recorded kernel audit](lean/check.txt). All paths below are relative to this directory.

## Reproduce the checks

Use Python 3.13 with SymPy 1.14.0 as specified in [requirements-checks.txt](requirements-checks.txt). Run with assertions enabled.

```text
python -B -X utf8 verify.py
```

This offline command checks LaTeX labels, references, theorem numbering and source markers, the archived CSV hash, and three original scripts against the transcripts in [verification/expected](verification/expected). It also runs the [numerical certificate audit](certificates/audit.py), checks both sets of synthetic packets and recomputes Table 6 counts and times from the archived rows. It reconstructs Table 7 from timing repeats and checks all selections against the Table 5 trajectories. It also checks Table 8, the QR summaries, and the independently recorded tentative decisions. It also checks Table 9, including the recovery and stress records. It uses a single CPU process at a time. No raw dataset or PDF tool is needed.

| Script | Coverage |
|---|---|
| [audit.py](verification/audit.py) | Exact fractions for Table 1, energy and weighted-sum identities in Table 4, bounds at the smallest permitted sample size, and eight symbolic tests for the bordered systems in Section 8. It recomputes every row of Table 5 from the three recorded times per checkpoint. |
| [positive_test.py](verification/positive_test.py) | Nine small 3-SAT instances, including both outcomes. Checks distinct input rows, positive residuals, label bounds, the inner-product interval, perturbations, the competitor, and gains computed by direct rational refitting. |
| [recheck.py](verification/recheck.py) | Sample-space check of 1,256 clique indicators for Section 9. Additional regression tests for scalar bounds and finite query games from the underlying project are retained in this transcript. |

The Python checks exercise examples and verify calculations. They do not implement a general real-algebraic decision procedure or constitute a formal verification of the proofs. Theorem 1 uses exact observed outputs and absolute tolerances of at most 1/(10⁷ N⁴) on the other two summaries. Theorem 2 concerns exact summaries.

## Build and inspect the PDF

The current source is [paper.tex](paper.tex), including the bibliography. It uses the preprint option of the [official JMLR style](https://github.com/JmlrOrg/jmlr-style-file/blob/f413f638b407af76074813f8f88a82a7a5a81e9d/jmlr2e.sty). This is an independent research draft with no implied journal affiliation. The [previous Typst source](ridge-gains.typ) is retained for comparison. Use the [v1.3.0 build instructions](https://github.com/Myles-Li/ridge-gains/blob/v1.3.0/REPRODUCING.md#build-and-inspect-the-pdf) in that checkout for the previous PDF.

Install [Tectonic](https://tectonic-typesetting.github.io/) on PATH (tested with 0.17.0). Use Python 3.11 or newer and the [pinned inspection dependencies](requirements-build.txt). From the repository root run

```sh
python -m pip install -r requirements-build.txt
python -B build.py
python -B check_pdf.py
```

The builder retrieves [jmlr2e.sty](https://raw.githubusercontent.com/JmlrOrg/jmlr-style-file/f413f638b407af76074813f8f88a82a7a5a81e9d/jmlr2e.sty) from the pinned upstream revision and requires SHA-256 `a430a875d561235951800e4e21d2631e18ddf0b369646ec276f43ea5080f27c3`. Tectonic may download TeX resources on first use. For an offline rebuild, save that unmodified file with LF line endings, populate the TeX cache first, and run `python -B build.py --cached --style path/to/jmlr2e.sty`. The builder works in a temporary directory and replaces [the PDF](output/pdf/ridge-gains.pdf) only on success. To compare with the supplied PDF, use `python -B build.py --output rebuilt.pdf` followed by `python -B check_pdf.py rebuilt.pdf`. The default build timestamp is fixed. Engine or bundle changes may affect the bytes.

The PDF check covers the title, author metadata, paper size, fonts, layout bounds, page numbers, link targets and selected appendix values. The 26 pages were also inspected visually. The offline evidence checks compare Tables 5–9 to the LaTeX source, including both linked panels of Table 9. Source and layout checks do not certify the proofs. The Lean evidence and the timing records are unchanged from v1.3.0.

## Experimental records

The [benchmark protocol](benchmark/PROTOCOL.md) lists the data identifiers, archive hashes, split logic, timing boundaries and optional rerun procedure. Replaying Table 5 reads the archived trials. It does not measure new runtimes. Only the width-128 trials enter the table.

The [checkpoint CSV](benchmark/paths.csv) has SHA-256 `992336959a6ab500456f7344a309d046a35a3f7d6baa26e5d60e156aa86321b7`. The bundle manifest covers the supplied files before any local rebuild. Research attribution, data credits and disclosure appear on page 18. The formalization scope starts on page 17.

## Appendix A and Table 7

The [matched CPU and GPU protocol](benchmark/gpu/README.md) covers the original pilot, the two update policies, cross-checks using QR, precision failures and optional reruns from the source archives. The following offline command needs just the Python standard library.

```sh
python -B benchmark/gpu/report.py
```

This recomputes summaries from the archived records. The matched-device timings are fixed-step observations. Only Table 5 contains an equal-time prediction comparison.

## Appendix B and Table 8

The [fixed-width protocol](benchmark/gpu/SCREENING.md) distinguishes the original six-repeat GPU timing records from the short trace run, the two diagnostic replays and the untimed QR study. The [Lean notes](lean/README.md#explicit-candidate-pools) identify the cutoff theorem, assumptions and counterexample. This check needs only Python 3.10 or newer.

```sh
python -B benchmark/gpu/screen_report.py
```

The [optional reruns](benchmark/gpu/SCREENING.md#optional-reruns) include a CPU-only PyTorch test for restarts, ties and a floating-point failure. A fresh GPU timing run needs the prepared UCI data.

## Appendix C and Table 9

The [recovery protocol](benchmark/gpu/RECOVERY.md) describes the three GPU records, the control that holds the initial fit fixed and the limits of the floating-point checks. From the repository root, run the following standard-library command to check the recorded evidence and recompute the paired ratios.

```sh
python -B benchmark/gpu/recovery_report.py
```

[Optional reruns](benchmark/gpu/RECOVERY.md#optional-reruns) include CPU and GPU failure probes, matched eight-repeat timings, narrow-list stress cases and a separate recovery-location experiment. The [Lean mapping](lean/README.md#local-recovery) identifies the hypotheses needed for exact recovery.

## Numerical certificates

See the [checker instructions](certificates/README.md) for the exact decision test, the optional Table 6 rerun and the limits of the verification. The archived Lean reports in [check.txt](lean/check.txt) are regenerated separately by [replay.py](lean/replay.py).
