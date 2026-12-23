"""Verify recorded recovery decisions and reproduce Table 9 without CUDA."""
from pathlib import Path
from statistics import median as med
from collections import Counter
import argparse
import hashlib
import json
import math
import random
from recovery_example import example

HERE = Path(__file__).resolve().parent
METHODS = ("full", "whole", "suffix", "recheck", "online")
WIDTHS = (32, 64, 96, 128)


def read(file):
    return json.loads(file.read_bytes())


def check(data, archived):
    meta = data["meta"]
    if archived:
        assert meta["reps"] == 8
    assert meta["threads"] == 1 and meta["rng"] == 122264
    assert set(meta["sources"]) == {"repair.py", "recovery_run.py", "kernels.py",
                                    "variants.py", "screen.py", "run.py"}
    for name, expected in meta["sources"].items():
        assert hashlib.sha256((HERE/name).read_bytes()).hexdigest() == expected, name
    n = meta["reps"]
    assert n >= 2 and n % 2 == 0
    qr = {(c["task"], c["seed"]): c for c in read(HERE/"boundaries.json")["cases"]}
    refs = [r for r in read(HERE/"cuda.json")["results"] if r["mode"] == "full"]
    rng = random.Random(meta["rng"])
    rng.shuffle(refs)
    assert len(data["cases"]) == len(refs) == 32
    seen, error, mse_max = set(), [0.]*4, 0.
    for case, ref in zip(data["cases"], refs):
        key = tuple(case[k] for k in ("task", "seed", "policy"))
        assert key == tuple(ref[k] for k in ("task", "seed", "policy")) and key not in seen
        seen.add(key)
        cmp = qr[key[:2]]
        if archived:
            assert case["data_sha256"] == cmp["data_sha256"]
        assert [s["winner"] for s in cmp["steps"]] == ref["chosen"]
        widths = list(WIDTHS)
        rng.shuffle(widths)
        assert [b["width"] for b in case["blocks"]] == widths
        for block in case["blocks"]:
            rows = block["results"]
            assert set(rows) == set(METHODS)
            order = list(METHODS)
            for i in range(n + 1):
                rng.shuffle(order) if i == 0 or i % 2 else order.reverse()
                assert [rows[m]["place"][i] for m in order] == list(range(5))
            bad = [i for i, step in enumerate(cmp["steps"]) if step["needed"] > block["width"]]
            first = bad[0] if bad else 8
            for method, row in rows.items():
                assert len(row["place"]) == n + 1 and len(row["ms"]) == n
                assert all(math.isfinite(x) and x > 0 for x in row["ms"])
                assert row["extra_bytes"] > 0 and row["cold"] is False
                assert row["chosen"] == ref["chosen"]
                delta = abs(row["mse"] - ref["mse"])
                assert delta < 1e-10
                mse_max = max(mse_max, delta)
                # In this dataset every tentative winner agrees. A new run
                # that changes an index must be investigated separately.
                assert row["cut"] == dict(full=8, whole=0 if bad else 8, suffix=first,
                                          online=first, recheck=8)[method]
                assert row["rescored"] == (len(bad) if method == "recheck" else 0)
                if method in ("recheck", "suffix"):
                    assert row["tentative"] == ref["chosen"]
                    v = row["margins"]
                    assert len(v) == 8 and all(math.isfinite(x) for x in v)
                    assert [i for i, x in enumerate(v) if x <= 0] == bad
                    assert v == rows["suffix"]["margins"]
                if method in METHODS[2:]:
                    assert len(row["abs_error"]) == 8
                    for values in row["abs_error"]:
                        assert len(values) == 4 and all(0 <= x < 1e-8 for x in values)
                        error = list(map(max, error, values))
    print("Max absolute differences, H L beta r:", *(f"{x:.4g}" for x in error))
    print("Max held-out MSE difference:", f"{mse_max:.4g}")
    return data["cases"]


def blocks(cases, policy, width):
    return [(c["task"]+str(c["seed"]), b["results"])
            for c in cases if c["policy"] == policy for b in c["blocks"] if b["width"] == width]


def ratios(group, method, ref):
    return [med(r[method]["ms"])/med(r[ref]["ms"]) for _, r in group]


def table(cases, details=False):
    print("Policy width retries retained rechecked | whole/full | suffix recheck online"
          " (vs whole, vs full, wins vs whole/full)")
    lines = []
    for policy in ("rebuild", "incremental"):
        for k in WIDTHS:
            group = blocks(cases, policy, k)
            failed = [(s, r) for s, r in group if r["whole"]["cut"] == 0]
            saved = sum(r["suffix"]["cut"] for _, r in failed)
            extra = sum(r["recheck"]["rescored"] for _, r in group)
            hist = Counter(r["suffix"]["cut"] for _, r in failed)
            assert (len(failed), saved, extra) == {
                32:(9,13,47), 64:(6,8,16), 96:(1,6,1), 128:(0,0,0)}[k]
            fields = [policy, str(k), str(len(failed)), str(saved), str(extra),
                      f"{med(ratios(group, 'whole', 'full')):.3f}"]
            for name in METHODS[2:]:
                x, y = (ratios(group, name, other) for other in ("whole", "full"))
                fields.extend([f"{med(x):.3f}", f"{med(y):.3f}",
                               f"{sum(v<1 for v in x)}/{sum(v<1 for v in y)}"])
            print(" ".join(fields))
            lines.append(fields)
            if details:
                print("  First failures, steps numbered from one:", sorted((i+1,v) for i,v in hist.items()))
                print("  Peak additional MiB:", *(f"{max(r[m]['extra_bytes'] for _,r in group)/2**20:.2f}"
                                                        for m in METHODS))
                for s, r in group:
                    print(" ", s, "prefix", r["suffix"]["cut"],
                          "ms", *(f"{med(r[m]['ms']):.3f}" for m in METHODS),
                          "wins vs whole", *(sum(a < b for a,b in zip(r[m]["ms"], r["whole"]["ms"]))
                                               for m in METHODS[2:]))
    return lines


def aux_sources(record, script):
    assert set(record["sources"]) == {"repair.py", script, "kernels.py", "variants.py"}
    for name, expected in record["sources"].items():
        assert hashlib.sha256((HERE/name).read_bytes()).hexdigest() == expected


def stress(data, archived):
    aux_sources(data, "recovery_stress.py")
    qr = {(c["task"], c["seed"]): c for c in read(HERE/"boundaries.json")["cases"]}
    expected = {(task, seed, p) for task, seed in qr for p in ("rebuild", "incremental")}
    seen = set()
    corrections = Counter()
    worst = 0
    for case in data["cases"]:
        key = case["task"], case["seed"], case["policy"]
        assert key not in seen and key in expected
        seen.add(key)
        reference = qr[key[:2]]
        if archived:
            assert reference["data_sha256"] == case["data_sha256"]
        assert set(case["widths"]) == {"1", "4"}
        gold = [s["winner"] for s in reference["steps"]]
        for width, results in case["widths"].items():
            assert set(results) == set(METHODS[2:])
            miss = next((i for i,s in enumerate(reference["steps"]) if s["rank"] > int(width)), 8)
            reject = next((i for i,s in enumerate(reference["steps"]) if s["needed"] > int(width)), 8)
            assert reject <= miss
            trial = results["suffix"]["tentative"]
            assert len(trial) == 8 and all(0 <= j < 256 for j in trial)
            assert next((i for i in range(8) if trial[i] != gold[i]), 8) == miss
            if miss < 8:
                corrections[key[-1],width] += 1
            for name, row in results.items():
                assert row["chosen"] == gold and 0 <= row["max_beta"] < 1e-10
                worst = max(worst, row["max_beta"])
                assert row["cut"] == (miss if name == "recheck" else reject)
                if name != "online":
                    v = row["margins"]
                    assert row["tentative"] == trial and len(v) == 8
                    assert all(math.isfinite(x) for x in v)
                    assert next((i for i,x in enumerate(v) if x <= 0), 8) == reject
                    assert row["rechecks"] == (sum(x <= 0 for x in v) if name == "recheck" else 0)
    assert seen == expected
    for p in ("rebuild", "incremental"):
        assert [corrections[p,k] for k in ("1", "4")] == [14, 4]
    print(f"Stress: first disagreements on 14/16 and 4/16 paths per policy. Max beta error {worst:.4g}.")


def location(data, archived):
    aux_sources(data["meta"], "location.py")
    assert data["meta"]["seed"] == 2264
    rng = random.Random(2264)
    refs = [r for r in read(HERE/"cuda.json")["results"] if r["mode"] == "full"]
    rng.shuffle(refs)
    qr = {(c["task"], c["seed"]): c for c in read(HERE/"boundaries.json")["cases"]}
    seq = [(r, k) for r in refs for k in ([64,96] if (r["task"], r["seed"]) == ("wine",62) else [64])]
    assert len(data["cases"]) == len(seq) == 34
    groups = {}
    for c, (r, width) in zip(data["cases"], seq):
        assert all(c[key] == r[key] for key in ("task", "seed", "policy")) and c["width"] == width
        reference = qr[c["task"], c["seed"]]
        if archived:
            assert reference["data_sha256"] == c["data_sha256"]
        cut = next((i for i, v in enumerate(reference["steps"]) if v["needed"] > width), 8)
        rows = c["results"]
        assert set(rows) == {"initial", "suffix"}
        order = ["initial", "suffix"]
        for i in range(9):
            rng.shuffle(order) if i == 0 or i % 2 else order.reverse()
            assert [rows[m]["place"][i] for m in order] == [0,1]
        for name, row in rows.items():
            assert len(row["ms"]) == 8 and len(row["place"]) == 9
            assert all(0 < v and math.isfinite(v) for v in row["ms"])
            assert row["chosen"] == r["chosen"] and abs(row["mse"] - r["mse"]) < 1e-10
            assert row["cut"] == (0 if name == "initial" and cut < 8 else cut)
        group = "pass" if cut == 8 else "first" if not cut else "late" if width == 64 else "step7"
        groups.setdefault((r["policy"], group), []).append((r["task"]+str(r["seed"]),rows))
    for policy in ("rebuild", "incremental"):
        print("Location vs initial", policy, "pass, first, late, step7:",
              *(f"{med(ratios(groups[policy, g], 'suffix', 'initial')):.3f}"
                for g in ("pass", "first", "late", "step7")))


def primary(cases):
    for p in ("rebuild", "incremental"):
        group = blocks(cases, p, 64)
        for label, pred in [("no rejection", lambda i: i == 8), ("all retries", lambda i: i < 8),
                            ("step one", lambda i: i == 0), ("later", lambda i: 0 < i < 8)]:
            sub = [(s,r) for s,r in group if pred(r["suffix"]["cut"])]
            print(p, label, len(sub), "vs whole then full:",
                  *(f"{med(ratios(sub, m, ref)):.3f}" for ref in ("whole","full") for m in METHODS[2:]))


def crosscheck(cases):
    """Compare three shared widths across experiments and audit subset claims."""
    previous = {(c["task"], c["seed"], c["policy"]): c
                for c in read(HERE/"validation.json")["cases"]}
    for c in cases:
        a = previous[c["task"], c["seed"], c["policy"]]
        assert a["data_sha256"] == c["data_sha256"]
        for block in c["blocks"]:
            if block["width"] != 96:
                old = a["results"]["k"+str(block["width"])]
                assert old["fallback"][0] == (block["results"]["whole"]["cut"] == 0)
                assert all(abs(x-y) < 1e-10 for x,y in
                           zip(block["results"]["suffix"]["margins"], old["margins"]))
    doc = (HERE/"RECOVERY.md").read_text(encoding="utf-8")
    for p in ("rebuild", "incremental"):
        group = blocks(cases, p, 64)
        for rejected in (False, True):
            sub = [(s,r) for s,r in group if (r["whole"]["cut"] == 0) == rejected]
            cells = [p.capitalize(), "6 retries" if rejected else "10 passes"]
            for name in METHODS[2:]:
                a, b = [med(ratios(sub,name,x)) for x in ("whole","full")]
                cells.append(f"{a:.3f} ({b:.3f})")
                if rejected:
                    assert all(x >= y for _,r in sub for x,y in zip(r[name]["ms"],r["full"]["ms"]))
                for omit in ("power","bike","wine","concrete"):
                    remaining = [(s,r) for s,r in group if not s.startswith(omit)]
                    assert med(ratios(remaining,name,"full")) > 1
            assert "| " + " | ".join(cells) + " |" in doc
    print("Cross-run checks and width-64 subset comparisons matched.")


def main():
    if not __debug__:
        raise RuntimeError("Do not disable assertions.")
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--run", type=Path)
    parser.add_argument("--details", action="store_true")
    parser.add_argument("--stress", type=Path)
    parser.add_argument("--location", type=Path)
    args = parser.parse_args()
    example()
    archive = args.run is None
    cases = check(read(args.run or HERE/"recovery.json"), archive)
    lines = table(cases, args.details)
    primary(cases)
    if archive or args.stress:
        stress(read(args.stress or HERE/"stress.json"), not args.stress)
    if archive or args.location:
        location(read(args.location or HERE/"location.json"), not args.location)
    if archive:
        crosscheck(cases)
        src = (HERE.parent.parent/"paper.tex").read_text(encoding="utf-8")
        for row in lines:
            # Table 9 repeats factor and width in both panels.
            for panel in (row[:9], row[:2] + row[9:]):
                assert " & ".join(panel) + r" \\" in src.splitlines(), panel
    print("PASS. Recovery paths, deferred margins, factor checks and paired timings.")


if __name__ == "__main__":
    main()
