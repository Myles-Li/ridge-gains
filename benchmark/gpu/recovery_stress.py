"""Untimed stress run. Narrow pools force genuine corrections on real inputs."""
import argparse
import json
from pathlib import Path

import torch as t

import kernels as K
import run as base
import repair
from screen import digest

HERE = Path(__file__).resolve().parent


def replay(a, ref, k):
    policy = ref["policy"]
    ids, _, beta, _ = K.scan(a, policy, "full")
    if ids != ref["chosen"]:
        raise ArithmeticError("changed reference")
    record = {}
    for method in ("suffix", "recheck", "online"):
        audit = {}
        chosen, coef, cut, extra, cold = repair.recover(a, policy, k, method, audit=audit)
        delta = (coef-beta).abs().max().item()
        if chosen != ids or cold or not delta < 1e-10:
            raise ArithmeticError((policy, method, k, chosen, delta))
        audit.pop("states")
        record[method] = dict(chosen=chosen, cut=cut, rechecks=extra, max_beta=delta, **audit)
    return record


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--inputs", type=Path, default=base.LOCAL / "inputs")
    cli.add_argument("--out", type=Path, default=base.LOCAL / "stress.json")
    args = cli.parse_args()
    if args.out.exists():
        raise SystemExit("Choose a new output file.")
    t.set_num_threads(1)
    t.set_num_interop_threads(1)
    cases = []
    for ref in json.loads((HERE/"cuda.json").read_bytes())["results"]:
        if ref["mode"] != "full":
            continue
        task, seed = ref["task"], ref["seed"]
        file = args.inputs / f"{task}{seed}.npz"
        a = base.inputs(file, t.device("cuda"))
        cases.append(dict(task=task, seed=seed, policy=ref["policy"],
                          data_sha256=digest(file),
                          widths={k: replay(a, ref, k) for k in (1, 4)}))
    payload = dict(torch=str(t.__version__), gpu=t.cuda.get_device_name(), cases=cases,
                   sources={f: digest(HERE / f) for f in
                            ("repair.py", "recovery_stress.py", "kernels.py", "variants.py")})
    args.out.parent.mkdir(exist_ok=True, parents=True)
    with args.out.open("x", encoding="utf-8", newline="\n") as f:
        f.write(json.dumps(payload, allow_nan=False, separators=(",", ":")) + "\n")
    print(len(cases), "stress cases per width")


if __name__ == "__main__":
    main()
