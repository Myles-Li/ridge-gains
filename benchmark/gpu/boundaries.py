"""Untimed, independent QR check of fixed-width cutoff decisions on full paths."""
import argparse
import hashlib
import json
import os
from pathlib import Path

for key in ("OPENBLAS_NUM_THREADS", "MKL_NUM_THREADS", "OMP_NUM_THREADS", "BLIS_NUM_THREADS"):
    os.environ[key] = "1"

import numpy as np

HERE = Path(__file__).resolve().parent
LOCAL = HERE.parent / "rerun"


def residuals(H, B):
    """Remove the augmented old design by QR, including the ridge penalty."""
    n, p = H.shape
    Q, _ = np.linalg.qr(np.vstack((H, np.eye(p))), mode="reduced")
    B = np.pad(B, ((0, p), (0, 0)))
    return B - Q @ (Q.T @ B)


def path(a, expected):
    X, y, H = (a[k] for k in ("X", "y", "H"))
    n = len(y)
    q = n // 8
    rows = []
    for step, (W, b) in enumerate(zip(a["W"], a["b"])):
        Z = np.maximum(0, X @ W + b)
        R = residuals(H, np.column_stack((y, Z)))
        c2 = (Z.T @ R[:n, 0])**2
        gain = c2 / (1 + (R[:, 1:]**2).sum(axis=0))
        upper = c2 / (1 + (residuals(H[:q], Z[:q])**2).sum(axis=0))
        j = int(gain.argmax())
        if ((expected is not None and j != expected[step]) or not np.isfinite(upper).all()
                or not np.isfinite(gain).all() or (gain > upper + 1e-10).any()):
            raise ArithmeticError(f"QR replay failed at step {step + 1}")
        order = np.argsort(-upper, kind="stable")
        best = gain[j]
        threshold = best - 1e-9 * (1 + abs(best))
        required = int((upper >= threshold).sum())
        rank = int(np.flatnonzero(order == j)[0]) + 1
        frozen = c2 / (1 + (Z**2).sum(axis=0))
        frozen_rank = int(np.flatnonzero(np.argsort(-frozen, kind="stable") == j)[0]) + 1
        # Check every proper width directly using its own best evaluated score.
        peak = np.maximum.accumulate(gain[order])[:-1]
        margin = peak - 1e-9 * (1 + abs(peak)) - upper[order[1:]]
        if not np.array_equal(margin > 0, np.arange(1, len(b)) >= required):
            raise ArithmeticError("a width failed the cutoff equivalence")
        rows.append(dict(winner=j, rank=rank, frozen_rank=frozen_rank, needed=required,
                         nearest=float(np.min(abs(upper - threshold))),
                         min_abs_margin=float(np.min(abs(margin)))))
        H = np.column_stack((H, Z[:, j]))
    return rows


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--inputs", type=Path, default=LOCAL / "inputs")
    cli.add_argument("--out", type=Path, default=LOCAL / "boundaries.json")
    cli.add_argument("--data", type=Path, default=HERE.parent / "data")
    args = cli.parse_args()
    timing = json.loads((HERE / "screen.json").read_bytes())
    cases = []
    for ref in timing["cases"]:
        if ref["policy"] != "rebuild":
            continue
        task, seed = ref["task"], ref["seed"]
        f = args.inputs / f"{task}{seed}.npz"
        expected = ref["results"]["full"]["chosen"]
        with np.load(f, allow_pickle=False) as a:
            rows = path(a, expected)
        cases.append(dict(task=task, seed=seed, steps=rows,
                          data_sha256=hashlib.sha256(f.read_bytes()).hexdigest()))
        print(task, seed, "rank", max(r["rank"] for r in rows),
              "required", [r["needed"] for r in rows], flush=True)
    # Separate, untimed sensitivity check on four further splits per source.
    from prepare import read_checked, make
    extra = []
    for task in ("concrete", "wine", "power", "bike"):
        raw = read_checked(args.data, task)
        for seed in range(70, 74):
            X, y, H, pools, _, _, _ = make(raw, task, seed, 128)
            W, b = map(np.stack, zip(*pools))
            rows = path(dict(X=X, y=y, H=H, W=W, b=b), None)
            extra.append(dict(task=task, seed=seed, steps=rows))
            print(task, seed, "max rank", max(r["rank"] for r in rows),
                  "max required", max(r["needed"] for r in rows), flush=True)
    result = dict(numpy=np.__version__, cases=cases, extra=extra)
    args.out.parent.mkdir(exist_ok=True, parents=True)
    with args.out.open("x", encoding="utf-8", newline="\n") as fp:
        fp.write(json.dumps(result, indent=1, allow_nan=False) + "\n")


if __name__ == "__main__":
    main()
