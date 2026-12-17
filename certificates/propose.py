"""Untrusted CPU-only proposals and selective rational recovery."""
from fractions import Fraction as Q
from math import isfinite
from checker import Proof, dot, vec


def solve(A, b):
    """Gauss-Jordan on a positive definite Gram matrix, in float or Q."""
    rows = [list(row)+[v] for row,v in zip(A,b,strict=True)]
    for i, row in enumerate(rows):
        x = row[i]
        if x <= 0:
            raise ArithmeticError("lost positive pivot")
        row = rows[i] = [a/x for a in row]
        for j, g in enumerate(rows):
            if i != j:
                rows[j] = [a-g[i]*b for a,b in zip(g,row,strict=True)]
    return tuple(g[-1] for g in rows)


def gram(cols, l):
    return tuple(tuple(dot(u,v) + (l if i == j else 0)
                       for j,v in enumerate(cols)) for i,u in enumerate(cols))


def exact_fit(P, i):
    cols = tuple(zip(*P.H)) + (P.Z[i],)
    beta = solve(gram(cols,P.l), tuple(dot(col,P.y) for col in cols))
    return beta[:-1], beta[-1]


def finite(v):
    if not all(map(isfinite,v)):
        raise ArithmeticError("nonfinite proposal")
    return v


class FloatFit:
    def __init__(self, H, penalty):
        self.H = H
        self.cols = tuple(zip(*H))
        self.G = gram(self.cols, penalty)

    def fit(self, v):
        b = finite(solve(self.G, [dot(c,v) for c in self.cols]))
        r = finite(tuple(x-dot(row,b) for row,x in zip(self.H,v,strict=True)))
        return b,r


def select(P, prefix=None, *, float_stage=True, exact=True):
    """Return (certificate, work counts). Never accept an unchecked index."""
    n,m = P.n,P.m
    s = max(1,n//8) if prefix is None else prefix
    if type(s) is not int or not 1 <= s <= n:
        raise ValueError("invalid prefix")
    B = [None]*m
    lower = [None]*m
    fits = {}
    counts = dict(candidates=m, prefix_skips=0, full_float=0, exact_refits=0)
    zero = (Q(0),)*n

    def best():
        return min(fits,key=lambda i: (fits[i][0],i))

    def ruled_out(i,j):
        return lower[i] is not None and (lower[i] > fits[j][0] or
                                        (lower[i] == fits[j][0] and i > j))

    def result(j):
        _, w, a = fits[j]
        cert = Proof(j,w,a,tuple(zero if i == j else B[i] for i in range(m)))
        if not P.accepts(cert):
            raise RuntimeError("certificate rejected")
        return cert, counts

    def record(i,w,a):
        loss,r = P.primal(i,w,a)
        fits[i] = (loss,w,a)
        d = P.dual(i,r).value
        if lower[i] is None or d > lower[i]:
            B[i],lower[i] = r,d

    if float_stage:
        try:
            H = tuple(tuple(map(float,h)) for h in P.H)
            Z = tuple(tuple(map(float,z)) for z in P.Z)
            l = float(P.l)
            if not (0 < l and isfinite(l)):
                raise ArithmeticError("penalty outside float range")
            full, part = FloatFit(H,l), FloatFit(H[:s],l)
            beta,r = full.fit(tuple(map(float,P.y)))
            def proposal(z,F):
                u,d = F.fit(z[:len(F.H)])
                # Full correlation and a prefix or full auxiliary refit.
                den = l + dot(d,d) + l*dot(u,u)
                a = dot(z,r)/den
                finite((a,))
                return a,u,d

            for i,z in enumerate(Z):
                a,_,d = proposal(z,part)
                # Tail is shared with the old residual. Valid for any finite numbers.
                b = tuple(r[k]-a*d[k] for k in range(s)) + r[s:]
                B[i] = vec(finite(b))
                lower[i] = P.dual(i,B[i]).value
            for i in sorted(range(m),key=lambda h:(lower[h],h)):
                if fits and ruled_out(i,best()):
                    counts["prefix_skips"] += 1
                    continue
                a,u,_ = proposal(Z[i],full)
                w = vec(finite(tuple(c-a*x for c,x in zip(beta,u,strict=True))))
                record(i,w,Q(a))
                counts["full_float"] += 1
        except (ArithmeticError,ValueError):
            # Preserve every completed bound. The unverified proposal has no vote.
            counts["float_failure"] = True

    if fits:
        j = best()
        if all(i == j or ruled_out(i,j) for i in range(m)):
            return result(j)
    if not exact:
        raise ArithmeticError("unresolved without exact recovery")
    # The best attainable upper loss is nonincreasing. Keep all valid exclusions.
    order = sorted(range(m),key=lambda i:(lower[i] is not None,lower[i],i))
    if fits:
        j = best()
        order.remove(j)
        order.insert(0,j)
    for i in order:
        if fits and i != best() and ruled_out(i,best()):
            continue
        w,a = exact_fit(P,i)
        record(i,w,a)
        counts["exact_refits"] += 1
    return result(best())
