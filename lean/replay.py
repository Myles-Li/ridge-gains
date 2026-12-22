"""Fresh, serial kernel replay. Run inside the pinned Lake environment."""
from pathlib import Path
import os
import re
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parent
MODULES = ["Model", "Scale", "Rows", "Bounds", "Rounding", "Sound", "Witness",
           "Refit", "Gap", "Family", "Labels", "Screening", "Upper",
           "Dual", "Robust", "Check", "Exact", "Activation", "BoxCheck", "Examples",
           "Strict", "Close", "Shortlist", "Repair", "Probe", "Restore"]
AUDIT = ["Ridge.normalize", "Ridge.Tail.minimum", "Ridge.linear_gap", "Ridge.threshold",
         "Ridge.indistinguishable", "Ridge.Family.explicit_gap", "Ridge.approximation_test",
         "Ridge.positive_labels", "Ridge.rowTag_inj", "Ridge.Screen.exact_gain",
         "Ridge.Screen.no_false_discard", "Ridge.Screen.linear_upper",
         "Ridge.Cert.gap_identity",
         "Ridge.Cert.lower",
         "Ridge.Cert.residual_bound",
         "Ridge.Cert.certify",
         "Ridge.Cert.fixed_iff",
         "Ridge.Cert.robust",
         "Ridge.Check.margin_cast",
         "Ridge.Check.sound",
         "Ridge.Check.tight",
         "Ridge.Check.complete_at_zero",
         "Ridge.Cert.relu_transfer",
         "Ridge.Cert.joint",
         "Ridge.Check.box_cast",
         "Ridge.Check.box_sound",
         "Ridge.Check.Examples.close_pass",
         "Ridge.Check.Examples.close_wins",
         "Ridge.Check.Examples.first_tie",
         "Ridge.Check.Examples.later_tie_rejected",
         "Ridge.Check.Examples.excessive_rejected",
         "Ridge.Cert.strict_box",
         "Ridge.Cert.strict_iff",
         "Ridge.Cert.zero_blocks_strict",
         "Ridge.Cert.response",
         "Ridge.Cert.refitted_lead",
         "Ridge.Close.complete_squares",
         "Ridge.Close.close_strict",
         "Ridge.Close.close_flip",
         "Ridge.Screen.strict_shortlist",
         "Ridge.Screen.firstBest.unique",
         "Ridge.Screen.cutoff_iff",
         "Ridge.Screen.path_cutoff_iff",
         "Ridge.Screen.one_row_data",
         "Ridge.Screen.many_decoys",
         "Ridge.Repair.leading_le",
         "Ridge.Repair.first_failure",
         "Ridge.Repair.saved_state",
         "Ridge.Repair.suffix_replay",
         "Ridge.Repair.rechecked",
         "Ridge.Probe.stale",
         "Ridge.Repair.ridge_recovery"]
ALLOWED = {"propext", "Classical.choice", "Quot.sound"}


def run(*args, env):
    proc = subprocess.run(["lean", *args], cwd=ROOT, env=env, encoding="utf-8",
                          stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    if proc.returncode:
        raise SystemExit(proc.stdout)
    return proc.stdout.strip()


def main():
    env = dict(os.environ)
    version = run("--version", env=env)
    print(version, flush=True)
    if "version 4.33.1," not in version:
        raise SystemExit("Use the pinned Lean 4.33.1 toolchain.")
    cache = ROOT/".lake"
    cache.mkdir(exist_ok=True)
    sources = [Path("Ridge", name + ".lean") for name in MODULES] + [Path("Ridge.lean")]
    if sorted((ROOT/"Ridge").glob("*.lean")) != sorted(ROOT/p for p in sources[:-1]):
        raise SystemExit("Lean module inventory differs from the release.")
    with tempfile.TemporaryDirectory(dir=cache) as build:
        (Path(build)/"Ridge").mkdir()
        old = env.get("LEAN_PATH", "")
        env["LEAN_PATH"] = build + (os.pathsep + old if old else "")
        for src in sources:
            text = (ROOT/src).read_text(encoding="utf-8")
            if re.search(r"\b(sorry|admit|axiom|sorryAx|native_decide|unsafe)\b", text):
                raise SystemExit(f"Forbidden declaration or proof shortcut in {src}")
            out = Path(build)/src.with_suffix(".olean")
            msg = run("-j1", "-o", str(out), str(src), env=env)
            if msg:
                print(msg)
            print("checked", src.as_posix(), flush=True)
        audit = run("-j1", "Audit.lean", env=env)
        print(audit)
        # Lean reports a constructive proof with no dependencies differently.
        lines = [line for line in audit.splitlines() if line.strip()]
        if len(lines) != len(AUDIT):
            raise SystemExit("Unexpected number of audit declarations.")
        for name, line in zip(AUDIT, lines):
            if line == f"'{name}' does not depend on any axioms":
                continue
            match = re.fullmatch(r"'([^']+)' depends on axioms: \[([^\]]+)\]", line)
            if not match or match.group(1) != name:
                raise SystemExit("Unexpected audit declaration or output format: " + line)
            if set(match.group(2).split(", ")) - ALLOWED:
                raise SystemExit("Unexpected dependencies in " + name)
        for case, verdict, code, expected in [("accepted","ACCEPT",0,21),("rejected","REJECT",1,18)]:
            file = ROOT.parent/"certificates"/"evidence"/(case+".txt")
            proc = subprocess.run(["lean","-j1","--run","CheckPacket.lean",str(file)],
                         cwd=ROOT,env=env,encoding="utf-8",stdout=subprocess.PIPE,stderr=subprocess.STDOUT)
            if proc.returncode != code or proc.stdout.splitlines() != [verdict]*expected:
                raise SystemExit(f"Unexpected {case} replay. {proc.stdout[:500]}")
            print(f"Packet replay {verdict} x {expected}")
    print(f"PASS. Rebuilt {len(sources)} files and checked {len(AUDIT)} axiom reports.")


if __name__ == "__main__":
    main()
