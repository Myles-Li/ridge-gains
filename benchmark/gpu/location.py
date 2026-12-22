"""Isolate how much is saved by retaining selected steps, given the initial fit."""
import argparse
import json
import random
from contextlib import contextmanager
from pathlib import Path
import torch as t

import repair
import run as base
from screen import digest

HERE = Path(__file__).resolve().parent


@contextmanager
def override(initial):
    # Single-threaded diagnostic, scoped outside the timer. The original
    # filter sees the real margins. Only the subsequent restart location
    # changes, and only if at least one margin already failed.
    check = repair.reject_invalid

    def location(values):
        check(values)
        minimum = min(values)
        if minimum <= 0:
            values[0] = minimum if initial else values[0]

    repair.reject_invalid = location
    try:
        yield
    finally:
        repair.reject_invalid = check


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--inputs", type=Path, default=base.LOCAL / "inputs")
    cli.add_argument("--out", type=Path, default=base.LOCAL / "location.json")
    args = cli.parse_args()
    if args.out.exists():
        raise SystemExit("Choose a new output file.")
    t.set_num_threads(1)
    t.set_num_interop_threads(1)
    rng = random.Random(2264)
    refs = [r for r in json.loads((HERE / "cuda.json").read_bytes())["results"]
            if r["mode"] == "full"]
    rng.shuffle(refs)
    cases = []
    for ref in refs:
        task, seed = ref["task"], ref["seed"]
        file = args.inputs / f"{task}{seed}.npz"
        a = base.inputs(file, t.device("cuda"))
        # All primary splits plus the late width-96 failure identified in QR.
        for k in ([64, 96] if (task, seed) == ("wine", 62) else [64]):
            rows = {m: dict(ms=[], place=[]) for m in ("initial", "suffix")}
            order = list(rows)
            for i in range(9):
                if i == 0 or i % 2:
                    rng.shuffle(order)
                else:
                    order.reverse()
                for pos, name in enumerate(order):
                    with override(name == "initial"):
                        (ids, beta, cut, _, cold), ms = repair.timed(a, ref["policy"], k, "suffix")
                    row = rows[name]
                    mse = base.mse(a, ids, beta)
                    if (ids != ref["chosen"] or cold or not abs(mse - ref["mse"]) < 1e-10
                            or (i and row["cut"] != cut)):
                        raise ArithmeticError("control diverged")
                    row.update(chosen=ids, cut=cut, mse=mse)
                    row["place"].append(pos)
                    if i:
                        row["ms"].append(ms)
            cases.append(dict(task=task, seed=seed, policy=ref["policy"], width=k,
                              data_sha256=digest(file), results=rows))
    meta = dict(torch=str(t.__version__), gpu=t.cuda.get_device_name(), seed=2264,
                sources={f: digest(HERE / f) for f in
                         ("repair.py", "location.py", "kernels.py", "variants.py")})
    args.out.parent.mkdir(exist_ok=True, parents=True)
    with args.out.open("x", encoding="utf-8", newline="\n") as f:
        f.write(json.dumps(dict(meta=meta, cases=cases), allow_nan=False, separators=(",", ":")) + "\n")
    print(len(cases), "location controls")


if __name__ == "__main__":
    main()
