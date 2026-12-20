"""Reproduce Appendix B with fixed-size shortlists and diagnostic controls."""
import argparse
import hashlib
import json
import math
import random
from pathlib import Path

import torch as t

import kernels
import run as base
from variants import Control, scan_variant

HERE = Path(__file__).resolve().parent
METHODS = ("full", "reuse", "forced", "oracle", "k32", "k64", "k128")


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def timed(a, policy, name, storage):
    control = Control(name, storage)
    fallback = False
    provisional = None
    device = a["X"].device
    start = kernels.clock(device)
    if name in ("full", "reuse"):
        result = kernels.scan(a, policy, name)
    elif control.cap is None:
        result = scan_variant(a, policy, control)
    else:
        try:
            result = scan_variant(a, policy, control)
            provisional = result[0]
            margins = t.stack(control.margins)
            fallback = not (t.isfinite(margins) & (margins > 0)).all().item()
        except ArithmeticError:
            fallback = True
        if fallback:
            # Restart from the original design, discarding the tentative path.
            result = kernels.scan(a, policy, "full")
    elapsed = (kernels.clock(device) - start) / 1e6
    control.check()
    trace = {}
    if control.cap is not None:
        trace = dict(provisional=provisional,
                     margins=([v if math.isfinite(v) else None for v in margins.tolist()]
                              if provisional is not None else []),
                     reason=("arithmetic" if provisional is None else
                             "margin" if fallback else "accepted"))
    return result, elapsed, fallback, trace


def group(a, ref, rng, reps):
    storage = []
    policy = ref["policy"]
    rec, _, _, _ = timed(a, policy, "record", storage)
    if rec[0] != ref["chosen"]:
        raise ArithmeticError("recording disagrees with full reference")
    order = list(METHODS)
    rows = {m: dict(ms=[], inner=[], place=[], fallback=[]) for m in order}
    for rep in range(reps + 1):
        rng.shuffle(order)
        for place, name in enumerate(order):
            (ids, sizes, beta, inner), ms, failed, trace = timed(a, policy, name, storage)
            if ids != ref["chosen"]:
                raise ArithmeticError((name, ids, ref["chosen"]))
            if name in ("reuse", "forced", "oracle") and sizes != rec[1]:
                raise ArithmeticError("survivor count changed")
            row = rows[name]
            if rep:
                row["ms"].append(ms)
                row["inner"].append(inner)
                row["place"].append(place)
                row["fallback"].append(failed)
            if rep == reps:
                error = base.mse(a, ids, beta)
                if not abs(error - ref["mse"]) < 1e-10:
                    raise ArithmeticError("held-out MSE mismatch")
                row.update(mse=error, chosen=ids, **trace)
    return rows


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--inputs", type=Path, default=base.LOCAL / "inputs")
    cli.add_argument("--out", type=Path, default=base.LOCAL / "screen.json")
    cli.add_argument("--reps", type=int, default=6)
    args = cli.parse_args()
    if args.out.exists() or args.reps < 1:
        raise SystemExit("Choose a new output file and at least one timed repeat.")
    t.set_num_threads(1)
    t.set_num_interop_threads(1)
    if not t.cuda.is_available():
        raise SystemExit("CUDA required for timing. Use screen_report.py for offline checks.")
    device = t.device("cuda")
    rng = random.Random(5309)
    meta = dict(torch=str(t.__version__), cuda=t.version.cuda, gpu=t.cuda.get_device_name(),
                rng=5309, threads=t.get_num_threads(), reps=args.reps,
                source_sha256=digest(HERE / "kernels.py"),
                variants_sha256=digest(HERE / "variants.py"))
    old = json.loads((HERE / "cuda.json").read_bytes())["results"]
    cases = [row for row in old if row["mode"] == "full"]
    rng.shuffle(cases)
    probes = base.probes(device)
    result = []
    for j, ref in enumerate(cases, 1):
        task, seed = ref["task"], ref["seed"]
        file = args.inputs / f"{task}{seed}.npz"
        a = base.inputs(file, device)
        rows = group(a, ref, rng, args.reps)
        result.append(dict(task=task, seed=seed, policy=ref["policy"],
                           data_sha256=digest(file), results=rows))
        if j % 8 == 0:
            print(j, "of", len(cases), flush=True)
    meta["peak_MiB"] = t.cuda.max_memory_allocated() / 2**20
    payload = json.dumps(dict(meta=meta, probes=probes, cases=result), indent=1, allow_nan=False)
    args.out.parent.mkdir(exist_ok=True, parents=True)
    with args.out.open("x", encoding="utf-8", newline="\n") as f:
        f.write(payload + "\n")


if __name__ == "__main__":
    main()
