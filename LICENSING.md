# Licensing and attribution

These grants cover only the original contributions that the ridge-gains project has the right to license. Third-party terms and credits take precedence for third-party material. Nothing here restricts uses that do not require permission.

## Software and formal proofs

The [MIT License](LICENSE) applies to the project's original Python programs (`*.py`) and Lean proof and checker sources (`*.lean`), including the tests, build and verification scripts, comments within those files and original runnable code examples in the documentation. Keep the copyright and permission notices with copies or substantial portions of this software.

## Manuscript and documentation

The project's original [LaTeX source](paper.tex), [historical Typst source](ridge-gains.typ), [paper](output/pdf/ridge-gains.pdf), explanatory prose in the Markdown documentation, and original figures, charts and tables are licensed under [Creative Commons Attribution 4.0 International](https://creativecommons.org/licenses/by/4.0/) ([legal code](https://creativecommons.org/licenses/by/4.0/legalcode.en)). This covers the project's presentation of results. The source data have their own provenance below.

For attribution, identify the work by title, version or commit and project link. Include the license link, retain applicable notices and credit for earlier changes, and indicate any changes you made. A suggested credit for this edition follows.

> [*Exact Screening and Approximation Limits for Ridge Gains from Partial ReLU Activations*](https://github.com/Myles-Li/ridge-gains), ridge-gains, v1.3.1 (LaTeX edition of the 22 December 2026 manuscript), licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

When adapting a figure or text, add a short description of the changes. For precise provenance, link the commit used.

The manuscript uses the [official JMLR style](https://github.com/JmlrOrg/jmlr-style-file/blob/f413f638b407af76074813f8f88a82a7a5a81e9d/jmlr2e.sty). The [builder](build.py) obtains and verifies the unchanged file separately. The upstream style retains its own terms and is excluded from both grants above. The AI4Math 2.0 starter and original build and PDF checking helpers carry their own [MIT notice](STYLE-LICENSE). The project adapted them for this paper.

## Records, test inputs and third-party material

* [Benchmark checkpoints](benchmark/paths.csv) and the [pilot](benchmark/gpu/pilot.json), [CPU](benchmark/gpu/cpu.json) and [GPU](benchmark/gpu/cuda.json) records contain numerical results from selection steps. See the [experiment provenance](benchmark/gpu/README.md#recompute-the-table-offline). Appendix B adds [timings](benchmark/gpu/screen.json), [validation traces](benchmark/gpu/validation.json) and [QR summaries](benchmark/gpu/boundaries.json) under the same treatment. See the [record provenance](benchmark/gpu/SCREENING.md#records-and-timing-boundaries). Appendix C adds [paired recovery timings](benchmark/gpu/recovery.json), [narrow-list diagnostics](benchmark/gpu/stress.json) and [location controls](benchmark/gpu/location.json) under the same treatment. See the [timing and recovery protocol](benchmark/gpu/RECOVERY.md). The [audit CSV](certificates/evidence/uci.csv) contains trial summaries and [the recorded verdicts](certificates/evidence/uci-lean.txt) report checker outcomes. These files contain no trained model weights or raw UCI observations.
* The `accepted.txt`, `rejected.txt` and `close.txt` packets in [the evidence directory](certificates/evidence/) are synthetic test inputs from the [audit](certificates/audit.py) and [example](certificates/example.py). Locally generated real-data packets can contain training rows. They are excluded from this repository.
* The grants above do not assign a separate data license to machine-readable measurements, test inputs, logs, expected transcripts, checksums or dependency metadata. Original software that generates these files is covered by MIT. Original explanatory text and visualizations remain covered by CC BY 4.0.
* The four UCI datasets are credited under their own CC BY 4.0 terms in the [benchmark protocol](benchmark/PROTOCOL.md#dataset-credits). See also the [Table 6 transformations](certificates/README.md#reproduce-table-6) and [Tables 7–9 preparation](benchmark/gpu/prepare.py). The generated arrays include observations and are excluded. Preserve the relevant upstream notices when using those data.
* External problem statements, cited papers, quotations, libraries and tools, model artifacts, datasets and fonts (including fonts embedded in the PDF) retain their respective terms and attribution. The [Lean dependency manifest](lean/lake-manifest.json) and Python requirements identify external packages. The project grants no rights in third-party material on behalf of its owners.
