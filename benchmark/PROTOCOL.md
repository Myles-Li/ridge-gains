# Benchmark protocol for Table 5

The [matched CPU and GPU comparison](gpu/README.md) in Appendix A uses the primary inputs again. The [fixed-width study](gpu/SCREENING.md) in Appendix B uses the same timed inputs and adds untimed checks on seeds 70–73. The [local recovery study](gpu/RECOVERY.md) in Appendix C reuses the 16 timed inputs and compares checkpoints, additional scoring and switching immediately to full selection. Each experiment specifies its own timing boundaries.

## Inputs

The numerical record [paths.csv](paths.csv) contains the original checkpoint times, scores and held-out mean squared errors. The timed experiment used Windows on an Intel Core i9-13900HX, Python 3.13.7, NumPy 2.3.2, SciPy 1.16.2 and pandas 2.3.2. OpenBLAS was restricted to one thread. Timings vary with load.

Table 5 uses seeds 60 through 63 and initial random width 128 with penalty 1. Each seed is paired across methods for each of four data sources. The CSV also retains two width-32 sensitivity runs per source, excluded from Table 5.

## Optional rerun

Use [requirements.txt](requirements.txt) and place the original UCI archives under a local `data` directory adjacent to [run.py](run.py), using the filenames below. No source archives are bundled. This step is unnecessary for the offline verification. The rerun writes to `rerun/paths.csv` and leaves the archived measurements unchanged.

```text
python -B run.py
```

All four UCI data pages specify [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The data and transformations are credited in the paper and below.

| Required filename | Source and subset | SHA-256 of original archive |
|---|---|---|
| concrete.zip | [Yeh, 1998. Concrete Compressive Strength](https://doi.org/10.24432/C5PK67), original spreadsheet | `dad85d14de8aee4e07479daa774e6b569a313715b71a3b92c95a07cf91c2c9a7` |
| wine.zip | [Cortez et al., 2009. Wine Quality](https://doi.org/10.24432/C56S3T), white wine only | `3ed56667f4b828242bd732d7d1dd7f2861e54432239d7fa63877014cbb0304d4` |
| power.zip | [Tfekci and Kaya, 2014. Combined Cycle Power Plant](https://doi.org/10.24432/C5002N), first sheet | `cc7b2a4977c0a44e8221c91d9a7e5746b3c68186cff7e5c61c70af6432b98c7a` |
| bike.zip | [Fanaee-T, 2013. Bike Sharing](https://doi.org/10.24432/C5W894), hourly data | `b70182d0d0508e9abbb79306ce5c0cec34869000f8220175ac83d11dbe845401` |

[refit.py](refit.py) drops the Bike Sharing identifier, date, casual count and registered count. The first 80% of the chronology supplies the training rows for that dataset. Other sources use random row splits. Training is capped at 4,096 rows. Training means and standard deviations standardize inputs and targets. No held-out response informs selection.

## Dataset credits

The UCI pages link the four datasets to [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Their creators supply the data licenses independently of the [project licenses](../LICENSING.md). The source archives are not bundled. The table above identifies the subsets and archive hashes. The following credits retain the notices and publication references requested in the source archives.

* **[Concrete Compressive Strength](https://archive.ics.uci.edu/dataset/165/concrete+compressive+strength)** — Data copyright © Prof. I-Cheng Yeh. I.-C. Yeh, [Modeling of strength of high-performance concrete using artificial neural networks](https://doi.org/10.1016/S0008-8846%2898%2900165-3), *Cement and Concrete Research* 28(12), 1797–1808 (1998).
* **[Wine Quality](https://archive.ics.uci.edu/dataset/186/wine+quality)** — P. Cortez, A. Cerdeira, F. Almeida, T. Matos and J. Reis, [Modeling wine preferences by data mining from physicochemical properties](https://doi.org/10.1016/j.dss.2009.05.016), *Decision Support Systems* 47(4), 547–553 (2009).
* **[Combined Cycle Power Plant](https://archive.ics.uci.edu/dataset/294/combined+cycle+power+plant)** — P. Tüfekci, [Prediction of full load electrical power output of a base load operated combined cycle power plant using machine learning methods](https://doi.org/10.1016/j.ijepes.2014.02.027), *International Journal of Electrical Power & Energy Systems* 60, 126–140 (2014). H. Kaya, P. Tüfekci and F. S. Gürgen, *Local and Global Learning Methods for Predicting Power of a Combined Gas & Steam Turbine*, ICETCEE, 13–18 (2012).
* **[Bike Sharing](https://archive.ics.uci.edu/dataset/275/bike+sharing+dataset)** — H. Fanaee-T and J. Gama, [Event labeling combining ensemble detectors and background knowledge](https://doi.org/10.1007/s13748-013-0040-3), *Progress in Artificial Intelligence* 2, 113–127 (published online in 2013).

The same sources support Tables 6–8. The [certificate protocol](../certificates/README.md#reproduce-table-6) describes its sample caps, scaling and candidate generation. Keep the data attribution and change history when sharing adapted data.

## Measurement and replay

Each step draws 256 features from unit-normalized Gaussian directions with biases uniform on [−1, 1]. All methods use the same pool sequence and initial feature matrix, which includes the intercept and raw inputs. The generator uses 98000 plus the split seed. The hidden representation can diverge after methods make different choices.

[engine.py](engine.py) implements the kernels. The `reuse` method keeps the prefix cross-products and updates the prefix Cholesky factor. The `simple` method recomputes the factor and uses the entire surviving columns. Both take the first floor(N/8) rows and four pilots. After the pilots, more than 128 remaining candidates triggers a dense pass. The timed methods use binary64 and a score allowance of 10⁻⁹ times one plus the best pilot score. This allowance does not give a uniform rounding guarantee.

Each method is warmed up once. Three subsequent timings use randomized method order. The cumulative median at step 8 includes the first output fit, activations, scoring, copies and coefficient updates. It excludes data loading, initial hidden features, drawing candidate weights and held-out evaluation. Per pair, the faster exact baseline is the smaller of the step-8 medians for `full` and `block`. Ratios are computed within pairs before taking their median.

The time budget is the step-8 median of `frozen` in that pair. For each method, take the last completed step whose median cumulative time does not exceed this budget. Compare its held-out MSE with that of `reuse`. There is no online stopping policy or charge for an unfinished step. The checkpoint record is a short, hardware-dependent observation. It does not test the algorithmic cost of computing the optimal realizable bound.

The full trial includes nine methods. The `known`, `norm` and `gate` variants remain in the files for consistency with the recorded timing order. The six methods used in Table 5 are `full`, `block`, `simple`, `reuse`, `frozen` and `top8`.
