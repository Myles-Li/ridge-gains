"""Fresh, serial kernel replay. Run inside the pinned Lake environment."""
from pathlib import Path
import os
import re
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parent
MODULES = ["Model", "Scale", "Rows", "Bounds", "Rounding", "Sound", "Witness",
           "Refit", "Gap", "Family", "Labels", "Screening", "Upper"]
AUDIT = ["Ridge.normalize", "Ridge.Tail.minimum", "Ridge.linear_gap", "Ridge.threshold",
         "Ridge.indistinguishable", "Ridge.Family.explicit_gap", "Ridge.approximation_test",
         "Ridge.positive_labels", "Ridge.rowTag_inj", "Ridge.Screen.exact_gain",
         "Ridge.Screen.no_false_discard", "Ridge.Screen.linear_upper"]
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
        names = re.findall(r"'([^']+)' depends on axioms: \[([^\]]*)\]", audit)
        if [n for n, _ in names] != AUDIT:
            raise SystemExit("Unexpected audit declarations or output format.")
        for name, axioms in names:
            if set(axioms.split(", ")) - ALLOWED:
                raise SystemExit("Unexpected dependencies in " + name)
    print(f"PASS. Rebuilt {len(sources)} files and checked {len(AUDIT)} axiom reports.")


if __name__ == "__main__":
    main()
