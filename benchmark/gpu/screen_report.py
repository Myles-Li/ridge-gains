"""Recompute Appendix B from the stored traces. Python 3.10+, no torch."""
import argparse
import hashlib
import json
import math
import random
from fractions import Fraction
from pathlib import Path
from statistics import median

HERE = Path(__file__).resolve().parent
METHODS = ("full", "reuse", "forced", "oracle", "k32", "k64", "k128")
LABELS = ("Full", "Dynamic", "Replay + sync", "Replay", "Width 32", "Width 64", "Width 128")
POLICIES = ("rebuild", "incremental")
TASKS = ("concrete", "wine", "power", "bike")


def load(name):
    path = name if isinstance(name, Path) else HERE / name
    return json.loads(path.read_bytes())


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def key(c):
    return c["task"], c["seed"], c["policy"]


def check_qr(qr, ref, archived):
    cases = {}
    for category, start in (("cases", 60), ("extra", 70)):
        group = qr[category]
        keys = {(q["task"], q["seed"]) for q in group}
        assert len(group) == 16
        assert keys == {(t, s) for t in TASKS for s in range(start, start + 4)}
        for q in group:
            pair = q["task"], q["seed"]
            steps = q["steps"]
            assert len(steps) == 8
            if category == "cases":
                baseline = ref[pair + ("rebuild",)]
                assert [r["winner"] for r in steps] == baseline["chosen"]
                assert [r["frozen_rank"] for r in steps] == baseline["frozen_rank"]
                cases[pair] = q
            for r in steps:
                assert 0 <= r["winner"] < 256
                assert 1 <= r["rank"] <= r["needed"] <= 256
                assert 1 <= r["frozen_rank"] <= 256
                assert all(math.isfinite(r[k]) and r[k] > 0 for k in ("nearest", "min_abs_margin"))
        flat = [r for q in group for r in q["steps"]]
        ranks = [r["rank"] for r in flat]
        counts = [r["needed"] for r in flat]
        missed = [sum(v > k for v in counts) for k in (8, 32, 64, 128)]
        paths = [sum(max(r["needed"] for r in q["steps"]) > k for q in group)
                 for k in (8, 32, 64, 128)]
        frozen = sum(r["frozen_rank"] <= 8 for r in flat)
        if archived:
            expected = ((8, 98, 69, [117, 47, 16, 0], [16, 9, 6, 0]) if start == 60
                        else (4, 92, 62, [120, 52, 25, 0], [16, 10, 6, 0]))
            assert (max(ranks), max(counts), frozen, missed, paths) == expected
            assert min(r["min_abs_margin"] for r in flat) > 0.00027
        print(f"Seeds {start}-{start+3}: max winner rank {max(ranks)}, max required {max(counts)}, "
              f"frozen top eight {frozen}/128, failing states {missed}, paths {paths}")
    if archived:
        r = cases["wine", 62]["steps"][6]
        assert (r["winner"], r["rank"], r["needed"]) == (35, 2, 98)
    return cases


def check_run(data, reference, qr, archived, traced):
    meta = data["meta"]
    assert meta["source_sha256"] == digest(HERE / "kernels.py")
    assert meta["rng"] == 5309 and meta["threads"] == 1
    if traced:
        assert meta["variants_sha256"] == digest(HERE / "variants.py")
    count = meta.get("reps", 6)
    if archived:
        assert count == (1 if traced else 6)
        assert data["probes"] == load("cuda.json")["probes"]
    rng = random.Random(meta["rng"])
    order = list(reference)
    rng.shuffle(order)
    assert [key(c) for c in data["cases"]] == order
    results = {}
    max_error = 0
    for c in data["cases"]:
        name, seed, policy = k = key(c)
        ref = reference[k]
        rows = c["results"]
        assert set(rows) == set(METHODS)
        expected = qr[name, seed]
        if archived:
            assert c["data_sha256"] == expected["data_sha256"]
        permutation = list(METHODS)
        for rep in range(count + 1):
            rng.shuffle(permutation)
            if rep:
                for pos, m in enumerate(permutation):
                    assert rows[m]["place"][rep - 1] == pos
        for method, row in rows.items():
            assert row["chosen"] == ref["chosen"] and len(row["chosen"]) == 8
            assert math.isfinite(row["mse"]) and row["mse"] >= 0
            err = abs(row["mse"] - ref["mse"])
            assert err < 1e-10
            max_error = max(max_error, err)
            assert all(len(row[f]) == count for f in ("ms", "inner", "place", "fallback"))
            assert all(0 < inner <= outer < math.inf for inner, outer in
                       zip(row["inner"], row["ms"], strict=True))
            assert all(type(x) is bool for x in row["fallback"])
            if not method.startswith("k"):
                assert not any(row["fallback"])
                continue
            width = int(method[1:])
            flags = [r["needed"] > width for r in expected["steps"]]
            if archived:
                assert row["fallback"] == [any(flags)] * count
            if traced:
                if row["reason"] == "arithmetic":
                    assert not archived and row["fallback"][-1]
                    continue
                margins = row["margins"]
                assert len(margins) == 8
                failed = [x is None or x <= 0 for x in margins]
                assert row["fallback"][-1] == any(failed)
                assert row["reason"] == ("margin" if any(failed) else "accepted")
                if archived:
                    assert failed == flags and row["provisional"] == ref["chosen"]
                    assert all(math.isfinite(x) and abs(x) > 0.026 for x in margins)
        results[k] = rows
    print(f"Repeats {count}, 32 groups, 224 final paths, max absolute MSE difference "
          f"from Table 7 {max_error:.3g}")
    return results


def summarize(data, archived):
    table = {m: [] for m in METHODS}
    for policy in POLICIES:
        group = [(k, rows) for k, rows in data.items() if k[2] == policy]
        delta = [median(rows["forced"]["ms"]) - median(rows["oracle"]["ms"])
                 for _, rows in group]
        print(f"{policy}: paired sync difference {median(delta):.3f} ms, "
              f"positive in {sum(x > 0 for x in delta)}/16")
        if archived:
            assert (round(median(delta), 3), sum(x > 0 for x in delta)) == (
                (1.160, 15) if policy == "rebuild" else (2.184, 14))
        for method in METHODS:
            times = [median(r[method]["ms"]) for _, r in group]
            ratios = [v / median(r["full"]["ms"]) for v, (_, r) in zip(times, group)]
            wins = [f"{k[0]}-{k[1]}" for (k, _), v in zip(group, ratios) if v < 1]
            fallback = sum(any(r[method]["fallback"]) for _, r in group)
            if archived and policy == "incremental" and method == "k128":
                assert sum(v < .99 for v in ratios) == 1
                assert not any(all(x < y for x, y in zip(r[method]["ms"], r["full"]["ms"]))
                               for _, r in group)
            table[method].extend([f"{median(times):.3f}", f"{median(ratios):.3f}",
                                  str(len(wins)), str(fallback)])
            print(f"  {method} {median(times):.3f} ms, ratio {median(ratios):.3f}, "
                  f"fallback {fallback}, wins {sorted(wins)}")
    if archived:
        paper = (HERE.parents[1] / "ridge-gains.typ").read_text(encoding="utf-8")
        text = (HERE / "SCREENING.md").read_text(encoding="utf-8")
        for method, label in zip(METHODS, LABELS):
            cells = [label] + table[method]
            assert ",".join("[" + c + "]" for c in cells) in paper, cells
            assert "| " + " | ".join(cells) + " |" in text, cells
        print("Table 8, fixed-width decisions and replay controls checked.")


def main():
    if not __debug__:
        raise SystemExit("Run without Python optimization flags.")
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--run", type=Path, help="Optional fresh output from screen.py")
    cli.add_argument("--qr", type=Path, help="Optional QR output from boundaries.py")
    args = cli.parse_args()
    old = load("cuda.json")["results"]
    ref = {key(c): c for c in old if c["mode"] == "full"}
    assert len(ref) == 32
    qr = check_qr(load("boundaries.json"), ref, True)
    if args.qr:
        fresh = load(args.qr)
        check_qr(fresh, ref, False)
        old_qr = load("boundaries.json")
        for field in ("cases", "extra"):
            def features(data):
                return {(c["task"], c["seed"]): [
                    (z["winner"], z["rank"], z["frozen_rank"], z["needed"])
                    for z in c["steps"]] for c in data[field]}
            assert features(fresh) == features(old_qr), "QR ranks or cutoffs differ"
        print("Regenerated QR choices, ranks and cutoffs match both seed groups.")
    if args.run:
        summarize(check_run(load(args.run), ref, qr, False, True), False)
        return
    assert digest(HERE / "screen.json") == (
        "2f65c8693295a6c54fd20e9e291eecca7048ced5f1329da47aea8578282d86dd")
    data = check_run(load("screen.json"), ref, qr, True, False)
    check_run(load("validation.json"), ref, qr, True, True)
    # Eight rows with one old constant. Compare an explicit fit against a
    # lower bound from row one and the old penalty for every decoy.
    z = Fraction(5, 4)
    assert (9-4-4)**2 + 7*(9-4-4*z)**2 + 2*4**2 == 33 < Fraction(81, 2)
    assert (1+7*z)**2 / Fraction(3, 2) == Fraction(507, 8) < 14**2
    summarize(data, True)


if __name__ == "__main__":
    main()
