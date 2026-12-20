"""Regenerate the Table 5 primary inputs. The local arrays include observations."""
import argparse
import hashlib
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
BENCH = HERE.parent
sys.path.insert(0, str(BENCH))
from engine import make, np, f


def read_checked(data, name):
    protocol = (BENCH / "PROTOCOL.md").read_text(encoding="utf-8")
    filename = name + ".zip"
    digest = hashlib.sha256((data / filename).read_bytes()).hexdigest()
    if not any(line.startswith("| " + filename + " |") and digest in line
               for line in protocol.splitlines()):
        raise ValueError(f"Unexpected SHA-256 for {filename}: {digest}")
    return f.read(name, data)


def prepare(data, out):
    out.mkdir(parents=True, exist_ok=True)
    for name in ("concrete", "wine", "power", "bike"):
        a = read_checked(data, name)
        for seed in range(60, 64):
            X, y, H, pools, V, w, U = make(a, name, seed, 128)
            W, b = map(np.stack, zip(*pools))
            with (out / f"{name}{seed}.npz").open("xb") as target:
                np.savez(target, X=X, y=y, V=V, w=w, H=H, U=U, W=W, b=b)
        print(name, "verified archive, n =", len(y))


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--data", type=Path, default=BENCH / "data")
    cli.add_argument("--out", type=Path, default=BENCH / "rerun" / "inputs")
    args = cli.parse_args()
    prepare(args.data, args.out)
