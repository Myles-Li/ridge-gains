"""Exact reference verifier. No solver, tolerances, or numerical libraries."""
from dataclasses import dataclass
from fractions import Fraction as Q
from math import lcm


def rational(x):
    if isinstance(x, bool):
        raise ValueError("boolean supplied as a number")
    return Q(x)  # A Python float denotes the exact binary value already stored.


def vec(xs):
    return tuple(map(rational, xs))


def dot(u, v):
    return sum((x*y for x, y in zip(u, v, strict=True)), 0)


def scale(rows):
    return lcm(*(x.denominator for row in rows for x in row))


def units(v, d):
    return tuple(x.numerator * (d // x.denominator) for x in v)


@dataclass(frozen=True)
class Proof:
    j: int                  # zero-based winner
    w: tuple                # fitted coefficients for H
    a: Q                    # coefficient for the proposed winner
    B: tuple                # dual vector per rival, ignored at j


@dataclass(frozen=True)
class Dual:
    value: Q                # unscaled lower bound on the rival loss
    cross: Q                # z' b
    norm1: Q                # ||b||_1


class Problem:
    """Finite rational data. Z is candidate-major. All coefficients are penalized."""

    def __init__(self, H, y, Z, penalty=1):
        self.H = tuple(map(vec, H))
        self.y = vec(y)
        self.Z = tuple(map(vec, Z))
        self.l = rational(penalty)
        self.n, self.m = len(self.y), len(self.Z)
        if self.l <= 0 or self.n == 0 or self.m == 0 or len(self.H) != self.n:
            raise ValueError("need a positive penalty and nonempty conformable data")
        self.p = len(self.H[0])
        if any(len(h) != self.p for h in self.H) or any(len(z) != self.n for z in self.Z):
            raise ValueError("ragged or transposed matrix")
        # Common denominator of the data only. Each witness has its own denominator.
        D = self.D = scale(self.H + self.Z + (self.y, (self.l,)))
        self.h = tuple(units(row, D) for row in self.H)
        self.z = tuple(units(row, D) for row in self.Z)
        self.t = units(self.y, D)
        self.L = units((self.l,), D)[0]

    def primal(self, j, w, a):
        w, a = vec(w), rational(a)
        if type(j) is not int or not 0 <= j < self.m or len(w) != self.p:
            raise ValueError("invalid primal witness")
        A = scale((w, (a,)))
        v, c = units(w, A), units((a,), A)[0]
        r = tuple(A*y - dot(x, v) - c*z for y, x, z in zip(self.t, self.h, self.z[j], strict=True))
        loss = Q(dot(r, r) + self.D*self.L*(dot(v, v) + c*c), (self.D*A)**2)
        return loss, tuple(Q(x, self.D*A) for x in r)

    def dual(self, i, witness):
        b = vec(witness)
        if len(b) != self.n:
            raise ValueError("invalid dual witness")
        C = scale((b,))
        u = units(b, C)
        c = dot(self.z[i], u)
        e = sum(dot(col, u)**2 for col in zip(*self.h))
        num = self.L*(2*C*dot(self.t, u) - self.D*dot(u, u)) - e - c*c
        return Dual(Q(num, self.L*self.D*C*C), Q(c, self.D*C), Q(sum(map(abs, u)), C))

    def margins(self, proof, radius=0, activation=None):
        """Return the exact scaled margins in Ridge.Check.boxQ."""
        r = rational(radius)
        t = (Q(0),)*self.m if activation is None else vec(activation)
        if r < 0 or len(t) != self.m or min(t) < 0 or len(proof.B) != self.m:
            raise ValueError("invalid box or certificate size")
        j = proof.j
        loss, u = self.primal(j, proof.w, proof.a)
        g = abs(rational(proof.a))*t[j]
        extra = 2*g*(sum(map(abs, u)) + self.n*r) + self.n*g*g
        result = {}
        for i in range(self.m):
            b = vec(proof.B[i])
            if len(b) != self.n:
                raise ValueError("wrong witness length")
            if i == j:
                continue
            d = self.dual(i, b)
            label = self.n*r*r
            if r:
                label += 2*r*sum(abs(x-y) for x,y in zip(b,u,strict=True))
            h = t[i]*d.norm1
            result[i] = self.l*(d.value - loss - label - extra) - h*(2*abs(d.cross) + h)
        return result

    def accepts(self, proof, radius=0, activation=None):
        return all(v > 0 or (v == 0 and proof.j < i)
                   for i,v in self.margins(proof, radius, activation).items())

    def label_radius(self, proof, bits=48):
        """Largest accepted multiple of 2^-bits up to 1, for these fixed witnesses."""
        if not self.accepts(proof) or not isinstance(bits,int) or bits < 0:
            raise ValueError("invalid certificate or grid")
        loss, u = self.primal(proof.j, proof.w, proof.a)
        rows = []
        for i in range(self.m):
            if i != proof.j:
                b = vec(proof.B[i])
                rows.append((i,self.dual(i,b).value-loss,
                             2*sum(abs(x-y) for x,y in zip(b,u,strict=True))))
        den = 1 << bits
        lo, hi = 0, den+1
        while lo+1 < hi:
            mid = (lo+hi)//2
            r = Q(mid,den)
            def ok(i, gap, slope):
                s = gap-r*(slope+self.n*r)
                return s > 0 or (s == 0 and proof.j < i)
            if all(ok(*row) for row in rows):
                lo = mid
            else:
                hi = mid
        return Q(lo,den)
