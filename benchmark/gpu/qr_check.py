"""Independent augmented least-squares replay of the archived trajectories."""
import argparse
import json
import os
from pathlib import Path

for key in ("OPENBLAS_NUM_THREADS", "MKL_NUM_THREADS", "OMP_NUM_THREADS", "BLIS_NUM_THREADS"):
    os.environ[key] = "1"

import numpy as np

HERE = Path(__file__).resolve().parent


def replay(a, mode, record):
    H, U, X, V, y, w = (a[k] for k in ("H", "U", "X", "V", "y", "w"))
    n = len(y)
    ranks, margins = [], []
    for k, (W, b) in enumerate(zip(a["W"], a["b"])):
        # Project out the penalized old design without forming its Gram matrix.
        A = np.vstack((H, np.eye(H.shape[1])))
        Q, _ = np.linalg.qr(A, mode="reduced")
        Y = np.pad(y, (0, H.shape[1]))
        residual = Y - Q @ (Q.T @ Y)
        Z = np.maximum(0, X @ W + b)
        candidates = np.vstack((Z, np.zeros((H.shape[1], len(b)))))
        C = (Z.T @ residual[:n]) ** 2
        projected = candidates - Q @ (Q.T @ candidates)
        score = C / (1 + (projected**2).sum(axis=0))
        frozen = C / (1 + (Z**2).sum(axis=0))
        order = np.argsort(-frozen, kind="stable")
        if mode == "top8":
            score[order[8:]] = -np.inf
        j = int(score.argmax())
        if j != record["chosen"][k]:
            raise ArithmeticError((record["task"], record["seed"], mode, k, j))
        top = np.sort(score)[-2:]
        margins.append(float(top[1] - top[0]))
        ranks.append(int(np.flatnonzero(order == j)[0]) + 1)
        H = np.column_stack((H, Z[:, j]))
        U = np.column_stack((U, np.maximum(0, V @ W[:, j] + b[j])))
    beta = np.linalg.lstsq(np.vstack((H, np.eye(H.shape[1]))),
                           np.pad(y, (0, H.shape[1])), rcond=None)[0]
    err = abs(float(np.mean((U @ beta - w)**2)) - record["mse"])
    if not err < 1e-10 or not min(margins) > 0:
        raise ArithmeticError((mode, err, min(margins)))
    return ranks, min(margins), err


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--inputs", type=Path, default=HERE.parent / "rerun" / "inputs")
    args = cli.parse_args()
    records = json.loads((HERE / "cpu.json").read_text(encoding="utf-8"))["results"]
    for mode in ("full", "top8"):
        ranks, gaps, errors = [], [], []
        for r in records:
            if r["policy"] != "rebuild" or r["mode"] != mode:
                continue
            path = args.inputs / (r["task"] + str(r["seed"]) + ".npz")
            with np.load(path, allow_pickle=False) as a:
                order, gap, err = replay(a, mode, r)
            if mode == "full" and order != r["frozen_rank"]:
                raise ArithmeticError("frozen ranks differ")
            ranks.extend(order)
            gaps.append(gap)
            errors.append(err)
        if len(ranks) != 128:
            raise ValueError("incomplete experiment")
        print(mode, "128/128, in top eight", sum(j <= 8 for j in ranks),
              "max rank", max(ranks), "min margin", f"{min(gaps):.6g}",
              "max MSE difference", f"{max(errors):.3g}")


if __name__ == "__main__":
    main()
