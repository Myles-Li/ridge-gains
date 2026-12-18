"""Optional matched CPU/CUDA experiment. Run prepare.py first."""
import argparse
import hashlib
import itertools
import json
import platform
import random
import statistics
from pathlib import Path

import numpy as np
import torch as t
from kernels import choose, fit, scan, validate

HERE = Path(__file__).resolve().parent
LOCAL = HERE.parent / "rerun"
MODES = ("full", "reuse", "top8")
POLICIES = ("rebuild", "incremental")
SEED = 229


def probes(device):
    # Exercise the fallback and the tie policy, then the Section 15 near tie.
    opts = {"device": device, "dtype": t.float64}
    results = {}
    for name in ("duplicates", "close"):
        n = 16 if name == "duplicates" else 2
        H = t.ones((n, 1), **opts)
        y = t.ones(n, **opts)
        y[0] = 2
        Z = t.zeros((256, n), **opts)
        Z[:, 0] = 1
        if name == "close":
            Z[1, 1] = 2.0 ** -55
        flags, pivots = [], []
        L, beta, r = fit(H, y, flags)
        # Use an empty prefix when n = 2, so its ridge factor is the identity.
        S = fit(H[:n // 8], y[:n // 8], flags)[0]
        index, live = choose("reuse", Z, H, r, L, S, pivots)
        full, _ = choose("full", Z, H, r, L, S, pivots)
        validate(flags, pivots, beta, r)
        results[name] = dict(reuse=index.item(), full=full.item(), live=live)
    if results["duplicates"] != dict(reuse=0, full=0, live=256):
        raise ArithmeticError("unexpected duplicate handling")
    return results


def inputs(path, device):
    with np.load(path, allow_pickle=False) as q:
        a = {k: t.tensor(q[k], dtype=t.float64, device=device)
             for k in ("H", "X", "y", "W", "b", "V", "U", "w")}
    n, p = a["X"].shape
    rows = len(a["w"])
    shapes = dict(H=(n, p + 129), y=(n,), W=(8, p, 256), b=(8, 256),
                  V=(rows, p), U=(rows, p + 129), w=(rows,))
    if any(tuple(a[k].shape) != shape for k, shape in shapes.items()):
        raise ValueError("unexpected input dimensions")
    if not all(t.isfinite(x).all().item() for x in a.values()):
        raise ValueError("nonfinite input")
    return a


def mse(a, ids, beta):
    added = [(a["V"] @ W[:, j] + b[j]).relu()
             for W, b, j in zip(a["W"], a["b"], ids)]
    U = t.cat([a["U"], t.stack(added, dim=1)], 1)
    return ((U @ beta - a["w"]).square().mean()).item()


def trial(a, name, seed, rng, reps):
    order = list(itertools.product(POLICIES, MODES))
    rows = {}
    for rep in range(reps + 1):
        rng.shuffle(order)
        for place, key in enumerate(order):
            policy, mode = key
            ids, live, beta, ms = scan(a, policy, mode)
            if not rep:
                rows[key] = dict(task=name, seed=seed, policy=policy, mode=mode,
                                 chosen=ids, calls=live, reps=[], order=[place])
                continue
            row = rows[key]
            if (ids, live) != (row["chosen"], row["calls"]):
                raise ArithmeticError(f"nonrepeatable selection at {name}/{seed}/{key}")
            row["reps"].append(ms)
            row["order"].append(place)
            if rep == reps:
                row["ms"] = statistics.median(row["reps"])
                row["mse"] = mse(a, ids, beta)
    for policy in POLICIES:
        row = rows[policy, "full"]
        ranks = []
        ids, _, _, _ = scan(a, policy, "full", ranks)
        if ids != row["chosen"]:
            raise ArithmeticError("full-path diagnostic diverged")
        row["frozen_rank"] = ranks
    return list(rows.values())


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--inputs", type=Path, default=LOCAL / "inputs")
    cli.add_argument("--device", choices=("cuda", "cpu"), required=True)
    cli.add_argument("--out", type=Path)
    cli.add_argument("--reps", type=int, default=4)
    args = cli.parse_args()
    out = args.out or LOCAL / (args.device + ".json")
    if args.reps < 1 or out.exists():
        raise SystemExit("Use at least one repeat and a new output filename.")
    t.set_num_threads(1)
    t.set_num_interop_threads(1)
    cuda = args.device == "cuda"
    if cuda and not t.cuda.is_available():
        raise SystemExit("No CUDA device available. Use --device cpu for the control.")
    if cuda:
        t.backends.cuda.matmul.allow_tf32 = False
        t.backends.cudnn.allow_tf32 = False
    meta = dict(device=args.device, python=platform.python_version(),
                torch=str(t.__version__), numpy=np.__version__, os=platform.system(),
                order_seed=SEED, reps=args.reps, cpu_threads=t.get_num_threads(),
                kernels_sha256=hashlib.sha256((HERE / "kernels.py").read_bytes()).hexdigest())
    if cuda:
        meta.update(gpu=t.cuda.get_device_name(0), cuda=t.version.cuda)
    rng = random.Random(SEED)
    rows = []
    with t.no_grad():
        tests = probes(args.device)
        for name in ("concrete", "wine", "power", "bike"):
            for seed in range(60, 64):
                a = inputs(args.inputs / f"{name}{seed}.npz", args.device)
                rows.extend(trial(a, name, seed, rng, args.reps))
                print(name, seed, "complete", flush=True)
                del a
    if cuda:
        meta["peak_MiB"] = round(t.cuda.max_memory_allocated() / 2**20, 2)
    out.parent.mkdir(parents=True, exist_ok=True)
    payload = json.dumps(dict(meta=meta, probes=tests, results=rows),
                         indent=2, allow_nan=False)
    with out.open("x", encoding="utf-8", newline="\n") as f:
        f.write(payload + "\n")
    print(meta, tests)


if __name__ == "__main__":
    main()
