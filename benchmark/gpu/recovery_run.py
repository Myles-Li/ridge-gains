"""Matched CUDA benchmark for Appendix C. See RECOVERY.md."""
import argparse
import json
import math
import platform
import random
from pathlib import Path

import numpy as np
import torch as t

import kernels as K
import repair
import run as base
from screen import digest

HERE = Path(__file__).resolve().parent
WIDTHS = (32, 64, 96, 128)
METHODS = ("full", "whole", "suffix", "recheck", "online")
SEED = 122264
SOURCES = ("repair.py", "recovery_run.py", "kernels.py", "variants.py", "screen.py", "run.py")


def record(a, ref, width, rng, reps):
    """Warm up, then randomize every pair and reverse its second repeat."""
    policy = ref["policy"]
    order = list(METHODS)
    rows = {m: dict(ms=[], place=[]) for m in order}
    for rep in range(reps + 1):
        if rep == 0 or rep % 2:
            rng.shuffle(order)
        else:
            order.reverse()
        for position, name in enumerate(order):
            row = rows[name]
            if not rep:
                t.cuda.reset_peak_memory_stats()
                before = t.cuda.memory_allocated()
            (ids, beta, cut, rescored, cold), ms = repair.timed(a, policy, width, name)
            if not rep:
                row["extra_bytes"] = t.cuda.max_memory_allocated() - before
            else:
                row["ms"].append(ms)
            row["place"].append(position)
            error = base.mse(a, ids, beta)
            if (cold or ids != ref["chosen"] or not abs(error - ref["mse"]) < 1e-10
                    or not math.isfinite(ms) or ms <= 0):
                raise ArithmeticError((name, ids, cut, error, ms))
            if rep and (cut != row["cut"] or rescored != row["rescored"]
                        or abs(error - row["mse"]) > 1e-12):
                raise ArithmeticError("inconsistent replay")
            row.update(chosen=ids, cut=cut, rescored=rescored, mse=error, cold=cold)
            del beta
    return rows


def diagnostics(a, ref, group):
    """No timing. Independently refit each dense prefix with the old runner."""
    policy = ref["policy"]
    H = a["H"]
    gold = []
    for i, j in enumerate(ref["chosen"]):
        sub = dict(a, W=a["W"][:i+1], b=a["b"][:i+1])
        ids, _, beta, _ = K.scan(sub, policy, "full")
        if ids != ref["chosen"][:i+1]:
            raise ArithmeticError("inconsistent reference prefix")
        Z = (a["W"][i].T @ a["X"].T + a["b"][i, :, None]).relu()
        H = t.cat((H, Z[j, :, None]), 1)
        L = t.linalg.cholesky(H.T @ H + t.eye(H.shape[1], device=H.device, dtype=H.dtype))
        gold.append((H, L, beta, a["y"] - H @ beta))
    for row in group:
        width = row["width"]
        for name in METHODS[2:]:
            d = row["results"][name]
            audit = {}
            ids, _, cut, count, cold = repair.recover(a, policy, width, name, audit=audit)
            if ((ids, cut, count, cold) != (d["chosen"], d["cut"], d["rescored"], False)
                    or len(audit["states"]) != len(gold)):
                raise ArithmeticError("trace mismatch")
            # Record maximum absolute errors separately at every step.
            diffs = t.stack([t.stack([(x-y).abs().max() for x, y in zip(state, target)])
                             for state, target in zip(audit.pop("states"), gold)])
            if not (diffs < 1e-8).all().item():
                raise ArithmeticError("checkpoint discrepancy")
            d.update(abs_error=diffs.tolist(), **audit)


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--inputs", type=Path, default=base.LOCAL / "inputs")
    cli.add_argument("--out", type=Path, default=base.LOCAL / "recovery.json")
    cli.add_argument("--reps", type=int, default=8)
    args = cli.parse_args()
    if args.out.exists() or args.reps < 2 or args.reps % 2:
        raise SystemExit("Choose a new output and a positive even repeat count.")
    t.set_num_threads(1)
    t.set_num_interop_threads(1)
    if not t.cuda.is_available():
        raise SystemExit("CUDA required for this benchmark.")
    rng = random.Random(SEED)
    refs = [r for r in json.loads((HERE / "cuda.json").read_bytes())["results"]
            if r["mode"] == "full"]
    rng.shuffle(refs)
    meta = dict(torch=str(t.__version__), numpy=np.__version__, python=platform.python_version(),
                cuda=t.version.cuda, gpu=t.cuda.get_device_name(), threads=t.get_num_threads(),
                rng=SEED, reps=args.reps, sources={f: digest(HERE / f) for f in SOURCES})
    cases = []
    for j, ref in enumerate(refs, 1):
        task, seed = ref["task"], ref["seed"]
        file = args.inputs / f"{task}{seed}.npz"
        a = base.inputs(file, t.device("cuda"))
        widths = list(WIDTHS)
        rng.shuffle(widths)
        group = []
        for width in widths:
            rows = record(a, ref, width, rng, args.reps)
            group.append(dict(width=width, results=rows))
        diagnostics(a, ref, group)
        cases.append(dict(task=task, seed=seed, policy=ref["policy"],
                          data_sha256=digest(file), blocks=group))
        print(j, "of", len(refs), task, seed, ref["policy"], flush=True)
        del a
    payload = json.dumps(dict(meta=meta, cases=cases), allow_nan=False, separators=(",", ":"))
    args.out.parent.mkdir(exist_ok=True, parents=True)
    with args.out.open("x", encoding="utf-8", newline="\n") as f:
        f.write(payload + "\n")


if __name__ == "__main__":
    main()
