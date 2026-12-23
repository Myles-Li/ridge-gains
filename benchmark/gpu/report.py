"""Recompute paired results with the standard library, without importing torch."""
import argparse
import csv
import hashlib
import itertools
import json
import math
import random
from fractions import Fraction
from pathlib import Path
from statistics import median

HERE = Path(__file__).resolve().parent
TASKS = ("concrete", "wine", "power", "bike")
PAIRS = list(itertools.product(TASKS, range(60, 64)))
MODES = ("full", "reuse", "top8")
POLICIES = ("rebuild", "incremental")


def cpu_reference():
    with (HERE.parent / "paths.csv").open(encoding="utf-8-sig", newline="") as f:
        rows = {(r["name"], int(r["seed"]), r["mode"], int(r["step"])): r
                for r in csv.DictReader(f) if r["h"] == "128" and r["mode"] in MODES}
    assert len(rows) == 16 * 3 * 9
    return rows


def probes(tests):
    assert tests["duplicates"] == {"reuse": 0, "full": 0, "live": 256}
    # A penalized constant, y=(2,1), z=(1,t). The exact residual is (1,0).
    def gain(t):
        return 1 / (2 + t*t - (1+t)**2 / 3)
    a, b = gain(Fraction(0)), gain(Fraction(1, 2**55))
    assert b > a and float(b) == float(a)
    case = tests["close"]
    assert case["live"] == 256
    return (case["full"], case["reuse"])


def analyze(path, reference, archived, reference_ranks=None):
    raw = json.loads(path.read_text(encoding="utf-8"))
    meta = raw["meta"]
    pilot = path.name == "pilot.json" and "device" not in meta
    policies = POLICIES[:1] if pilot else POLICIES
    count = 4 if pilot else meta["reps"]
    if pilot:
        assert hashlib.sha256(path.read_bytes()).hexdigest() == (
            "a7b134498541c36092f4a0cb4f08d2ce7d2c9893b199b63f47f4883463b7fb07")
    else:
        assert meta["kernels_sha256"] == hashlib.sha256((HERE / "kernels.py").read_bytes()).hexdigest()
        assert meta["cpu_threads"] == 1 and meta["order_seed"] == 229
        rng = random.Random(meta["order_seed"])
        outcome = probes(raw["probes"])
        if archived:
            assert count == 4 and meta["device"] == path.stem
            assert outcome == (0, 0)
        print(f"{meta['device']} near tie: full/reuse {outcome}, exact winner 1")
    data = {(r["task"], r["seed"], r.get("policy", "rebuild"), r["mode"]): r
            for r in raw["results"]}
    assert len(raw["results"]) == len(data) == len(PAIRS) * len(policies) * 3
    for name, seed in PAIRS:
        order = list(itertools.product(policies, MODES))
        if not pilot:
            for rep in range(count + 1):
                rng.shuffle(order)
                for idx, (policy, mode) in enumerate(order):
                    assert data[name, seed, policy, mode]["order"][rep] == idx
    table = []
    for policy in policies:
        rows = {m: [data[n, s, policy, m] for n, s in PAIRS] for m in MODES}
        label = ("pilot" if pilot else meta["device"]) + "/" + policy
        for mode in MODES:
            times, ratios, names = [], [], []
            matches, shorter, lower, higher = 0, 0, 0, 0
            for (name, seed), r, f in zip(PAIRS, rows[mode], rows["full"], strict=True):
                assert len(r["reps"]) == count and all(0 < v < math.inf for v in r["reps"])
                assert r["ms"] == median(r["reps"])
                assert len(r["chosen"]) == len(r["calls"]) == 8
                assert all(type(j) is int and 0 <= j < 256 for j in r["chosen"])
                assert 0 <= r["mse"] < math.inf
                ref = [reference[name, seed, mode, i] for i in range(1, 9)]
                if archived:
                    assert r["chosen"] == [int(x["j"]) for x in ref]
                    assert abs(r["mse"] - float(ref[-1]["mse"])) < 1e-10
                    if mode == "full" and not pilot:
                        assert r["frozen_rank"] == reference_ranks[name, seed]
                if mode == "reuse":
                    assert all(4 <= num <= 256 for num in r["calls"])
                    if archived:
                        assert r["calls"] == [int(float(x["live"])) for x in ref]
                else:
                    assert r["calls"] == [256 if mode == "full" else 8] * 8
                times.append(r["ms"])
                ratios.append(r["ms"] / f["ms"])
                names.append(name)
                shorter += r["ms"] < f["ms"]
                lower += r["mse"] < f["mse"] - 1e-12
                higher += r["mse"] > f["mse"] + 1e-12
                matches += sum(i == j for i, j in zip(r["chosen"], f["chosen"], strict=True))
            if mode == "full":
                full_ms = median(times)
                continue
            if mode == "reuse":
                prefix = [median(times), median(ratios), shorter]
            else:
                table.append((label, full_ms, *prefix, median(times), median(ratios), shorter))
            if archived:
                expected = (128, 0, 0) if mode == "reuse" else (56, 5, 9)
                assert (matches, lower, higher) == expected
            by_task = [round(median(r for n, r in zip(names, ratios) if n == k), 3)
                       for k in TASKS]
            print(f"{label} {mode}: full {full_ms:.3f} ms, method {median(times):.3f} ms, "
                  f"ratio {median(ratios):.3f}, faster {shorter}/16, matches {matches}/128, "
                  f"lower/higher MSE {lower}/{higher}, by task {by_task}")
        live = [v for r in rows["reuse"] for v in r["calls"]]
        fallback = sum(v > 132 for v in live)
        tail = sum(260 if v > 132 else v for v in live)
        work = sum(256 * (n // 8) + (260 if v > 132 else v) * (n - n // 8)
                   for (name, seed), row in zip(PAIRS, rows["reuse"])
                   for n in [int(reference[name, seed, "full", 1]["n"])]
                   for v in row["calls"])
        dense = sum(8 * 256 * int(reference[name, seed, "full", 1]["n"])
                    for name, seed in PAIRS)
        print(f"  prefix: {tail} tail evaluations, max live {max(live)}, "
              f"{fallback} fallbacks, {work}/{dense} candidate-row products")
        if not pilot:
            ranks = [j for r in rows["full"] for j in r["frozen_rank"]]
            assert len(ranks) == 128 and all(1 <= j <= 256 for j in ranks)
            if archived:
                assert sum(j <= 8 for j in ranks) == 69 and max(ranks) == 68
            print(f"  on the full path: {sum(j <= 8 for j in ranks)}/128 in top eight, "
                  f"worst frozen rank {max(ranks)}")
        if archived:
            assert (tail, max(live), fallback, work, dense) == (4242, 98, 0, 26897492, 105955328)
    return table


def main():
    if not __debug__:
        raise SystemExit("Do not use Python optimization flags.")
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("files", nargs="*", type=Path, help="Optional new runs to summarize")
    args = cli.parse_args()
    ref = cpu_reference()
    if args.files:
        for path in args.files:
            analyze(path, ref, False)
        return
    archived_cpu = json.loads((HERE / "cpu.json").read_text(encoding="utf-8"))["results"]
    ranks = {(r["task"], r["seed"]): r["frozen_rank"] for r in archived_cpu
             if r["mode"] == "full" and r["policy"] == "rebuild"}
    paper = (HERE.parents[1] / "paper.tex").read_text(encoding="utf-8")
    protocol = (HERE / "README.md").read_text(encoding="utf-8")
    overview = (HERE.parents[1] / "README.md").read_text(encoding="utf-8")
    timing = {}
    for name in ("pilot.json", "cpu.json", "cuda.json"):
        table = analyze(HERE / name, ref, True, ranks)
        for label, full, prefix, ratio, wins, top, t_ratio, t_wins in table:
            device, policy = label.split("/")
            title = {"pilot": "GPU pilot", "cuda": "GPU", "cpu": "CPU"}[device]
            line = (f"{title} & {policy} & {full:.2f} & {prefix:.2f} & {ratio:.3f} & {wins} & "
                    f"{top:.2f} & {t_ratio:.3f} & {t_wins}" + r" \\")
            assert line in paper.splitlines(), line
            if device != "pilot":
                timing[device, policy] = ratio
            md = (f"| {policy} | {full:.2f} | {prefix:.2f} | {ratio:.3f} | {wins}/16 | "
                  f"{top:.2f} | {t_ratio:.3f} | {t_wins}/16 |")
            assert md in protocol, md
    for policy in POLICIES:
        cpu, gpu = timing["cpu", policy], timing["cuda", policy]
        assert f"| {cpu:.3f} | {gpu:.3f} |" in overview
    print("Table 7 and all archived paths checked.")


if __name__ == "__main__":
    main()
