"""Plain rational interchange with lean/CheckPacket.lean."""
from checker import Problem, Proof, rational
from pathlib import Path


def packet(P, proof, radius=0, activation=None):
    t = (0,)*P.m if activation is None else tuple(activation)
    # Validate dimensions and scalar types even for intentionally failing probes.
    P.margins(proof, radius, t)
    rows = ((P.l, proof.a, radius), *P.H, P.y, *P.Z, proof.w, *proof.B, t)
    words = [str(P.n), str(P.p), str(P.m), str(proof.j)]
    for row in rows:
        for x in row:
            f = rational(x)
            words.append(f"{f.numerator}/{f.denominator}")
    return " ".join(words)


def unpack(line):
    words = line.split(" ")
    n,p,m,j = map(int,words[:4])
    if min(n,p,m,j) < 0 or len(words) != 7+n*p+n+2*m*n+p+m:
        raise ValueError("malformed packet")
    q = iter(map(rational,words[4:]))
    def take(k):
        return tuple(next(q) for _ in range(k))
    lam,a,r = take(3)
    H,y,Z = [take(p) for _ in range(n)],take(n),[take(n) for _ in range(m)]
    w,B,t = take(p),tuple(take(n) for _ in range(m)),take(m)
    return Problem(H,y,Z,lam),Proof(j,w,a,B),r,t


if __name__ == "__main__":
    import sys
    lines = Path(sys.argv[1]).read_text(encoding="ascii").splitlines()
    if not lines:
        raise SystemExit("empty packet file")
    failed = False
    for s in lines:
        P,w,r,t = unpack(s)
        good = P.accepts(w,r,t)
        print("ACCEPT" if good else "REJECT")
        failed |= not good
    sys.exit(int(failed))
