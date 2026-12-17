"""Exact label-only tests with reoptimized coefficients and fixed feature columns.

All input numbers are rational. A failed strict test supplies a label shift
where a rival ties or beats the nominated winner. Ties may keep their index.
"""
from dataclasses import dataclass
from checker import dot, Q, rational
from propose import gram, solve


def sign(x):
    return 1 if x >= 0 else -1


def add(y, d):
    return tuple(a+b for a,b in zip(y,d,strict=True))


def floor_box(h,y,r):
    return dot(h,y)-r*sum(map(abs,h))


def ratio(f,g,y,r):
    """Maximize |g.(y+d)| / f.(y+d) when the denominator stays positive."""
    if floor_box(f,y,r) <= 0:
        raise ValueError("the box crosses the incumbent's zero hyperplane")
    t = Q(0)
    while True:
        # Maximize both signed excesses at this t. Any tied sign is usable.
        def corner(s):
            h = tuple(s*b-t*a for a,b in zip(f,g,strict=True))
            d = tuple(r*sign(x) for x in h)
            return dot(h,add(y,d)),d
        excess,d = max(corner(1),corner(-1))
        if excess == 0:
            break
        if excess < 0:
            raise ArithmeticError("lost feasible ratio")
        point=add(y,d)
        nxt=abs(dot(g,point))/dot(f,point)
        if nxt <= t:
            raise ArithmeticError("ratio failed to increase")
        t=nxt
    # Independent inequalities and attainment used by Ridge.Cert.strict_iff.
    for s in (1,-1):
        v = tuple(t*a+s*b for a,b in zip(f,g,strict=True))
        if floor_box(v,y,r) < 0:
            raise ArithmeticError("invalid upper witness")
    p=add(y,d)
    if abs(dot(g,p)) != t*dot(f,p):
        raise ArithmeticError("ratio not attained")
    return t,d


@dataclass(frozen=True)
class Test:
    strict: bool
    rival: int | None
    shift: tuple | None
    ratios: tuple


class Stability:
    def __init__(self,P):
        self.P=P
        cols=tuple(zip(*P.H))
        G=gram(cols,P.l)
        self.forms=[]
        self.den=[]
        for z in P.Z:
            u=solve(G,[dot(h,z) for h in cols])
            v=tuple(x-dot(h,u) for x,h in zip(z,P.H,strict=True))
            if any(dot(col,v)!=P.l*h for col,h in zip(cols,u,strict=True)):
                raise ArithmeticError("normal equations failed")
            self.forms.append(v)
            self.den.append(P.l+dot(v,v)+P.l*dot(u,u))

    def gains(self,y):
        return [dot(v,y)**2/d for v,d in zip(self.forms,self.den,strict=True)]

    def check(self,j,r):
        P=self.P
        r=rational(r)
        if r < 0 or type(j) is not int or not 0 <= j < P.m:
            raise ValueError("invalid index or radius")
        if P.m==1:
            return Test(True,None,None,())
        raw=self.forms[j]
        orient=sign(dot(raw,P.y))
        f=tuple(orient*x for x in raw)
        pairs=[]
        def fail(i,d):
            gains=self.gains(add(P.y,d))
            if gains[j]>gains[i] or any(abs(x)>r for x in d):
                raise ArithmeticError("invalid counterexample")
            return Test(False,i,d,tuple(pairs))
        if floor_box(f,P.y,r)<=0:
            size=sum(map(abs,f))
            scale=dot(f,P.y)/size if size else Q(0)
            return fail(int(j==0),tuple(-scale*sign(x) for x in f))
        for i,g in enumerate(self.forms):
            if i!=j:
                t,d=ratio(f,g,P.y,r)
                pairs.append((i,t,d))
                if self.den[j]*t*t >= self.den[i]:
                    return fail(i,d)
        return Test(True,None,None,tuple(pairs))


if __name__=="__main__":
    from example import close
    P,c=close()
    A=Stability(P)
    print("Fixed-fit certificate at 1/8:",P.accepts(c,Q(1,8)))
    for radius in (Q(1,4)-Q(1,10**16),Q(1,4)):
        test=A.check(c.j,radius)
        print("radius",radius,"strict",test.strict,"adverse shift",test.shift)
