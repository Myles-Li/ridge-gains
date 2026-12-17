"""Adversarial and independent exact tests. No network or optional libraries."""
import random
from fractions import Fraction as Q
from dataclasses import replace
from itertools import product
from pathlib import Path
from checker import Problem, Proof
from propose import select
from example import close
from stability import Stability, add
from packet import packet, unpack

ROOT = Path(__file__).resolve().parent


def reference(P, z):
    # Independent sample-space system. The proposal works in parameter space.
    X = [h+(v,) for h,v in zip(P.H,z,strict=True)]
    n = P.n
    R = [[(i==j)+sum(a*b for a,b in zip(x,u,strict=True))/P.l
          for j,u in enumerate(X)]+[P.y[i]] for i,x in enumerate(X)]
    for k in range(n):
        for i in range(k+1,n):
            c = R[i][k]/R[k][k]
            R[i] = [a-c*b for a,b in zip(R[i],R[k],strict=True)]
    sol = [Q(0)]*n
    for i in reversed(range(n)):
        sol[i] = (R[i][-1]-sum(R[i][k]*sol[k] for k in range(i+1,n)))/R[i][i]
    return sum(a*b for a,b in zip(sol,P.y,strict=True))


def plain(P,c,i,rad=0,t=None):
    # Direct equation in fractions, independent of the packed integer arithmetic.
    y,H,Z,l,j,w,a,b=P.y,P.H,P.Z,P.l,c.j,c.w,c.a,c.B[i]
    t = t or [Q(0)]*P.m
    u = [y[k]-sum(H[k][h]*w[h] for h in range(P.p))-a*Z[j][k] for k in range(P.n)]
    primal = sum(v**2 for v in u) + l*(a*a+sum(x*x for x in w))
    h2 = sum(sum(b[k]*H[k][h] for k in range(P.n))**2 for h in range(P.p))
    zc = sum(b[k]*Z[i][k] for k in range(P.n))
    dual = sum(2*y[k]*b[k]-b[k]**2 for k in range(P.n))-(h2+zc**2)/l
    g = abs(a)*t[j]
    e = sum(2*rad*abs(b[k]-u[k])+rad**2+2*g*(abs(u[k])+rad)+g*g for k in range(P.n))
    h = t[i]*sum(map(abs,b))
    return l*(dual-primal-e) - 2*abs(zc)*h-h*h


def audit(P):
    truth = [reference(P,z) for z in P.Z]
    c,counts = select(P)
    assert c.j == truth.index(min(truth)) and P.accepts(c)
    t = [Q(i%3,200) for i in range(P.m)]
    for i,v in P.margins(c,Q(1,10),t).items():
        assert plain(P,c,i,Q(1,10),t)==v
    W = unpack(packet(P,c))
    assert W[0].accepts(*W[1:])
    return c, counts


def test_corners():
    P = Problem([[1],[1]], [2,1], [[0,0],[1,0]])
    c,_ = audit(P)
    rad = Q(1,64)
    t = [rad,rad]
    assert P.accepts(c,rad,t)
    box = P.margins(c,rad,t)[0]
    label = P.margins(c,rad)[0]
    signs = list(product((-rad,rad),repeat=P.n))
    actual = []
    for dy in signs:
        y = [a+b for a,b in zip(P.y,dy)]
        actual.append(plain(Problem(P.H,y,P.Z),c,0))
        for da,db in product(signs,repeat=2):
            Z = [[v+d for v,d in zip(z,dz)] for z,dz in zip(P.Z,(da,db))]
            U = Problem(P.H,y,Z)
            assert plain(U,c,0) >= box
            assert reference(U,U.Z[0]) > reference(U,U.Z[1])
    assert min(actual)==label
    print("Exact fixed-witness minimum at a label corner. Joint corners verified:",len(signs)**3)
    return packet(P,c,rad,t)


def stability_audit():
    rng = random.Random(777)
    P,c = close()
    A = Stability(P)
    assert A.check(1,Q(1,4)-Q(1,10**16)).strict
    flip=A.check(1,Q(1,4))
    assert not flip.strict and flip.shift==(Q(1,4),-Q(1,4))
    g=A.gains(add(P.y,flip.shift))
    assert g[0]>g[1]
    # Compare the support-function test with direct evaluation of every vertex.
    passed=0
    for trial in range(60):
        n,p,m=rng.randrange(1,5),rng.randrange(0,4),rng.randrange(2,6)
        y=[rng.randrange(-4,5) for _ in range(n)]
        H=[[rng.randrange(-3,4) for _ in range(p)] for _ in range(n)]
        Z=[[rng.randrange(0,5) for _ in range(n)] for _ in range(m)]
        P=Problem(H,y,Z,Q(1,3))
        A=Stability(P)
        j=max(range(m),key=A.gains(P.y).__getitem__)
        for r in (Q(0),Q(1,8),Q(1),Q(5)):
            result=A.check(j,r)
            sig=[]
            strict=True
            for d in product((-r,r),repeat=n):
                pt=add(P.y,d)
                gains=A.gains(pt)
                sig.append(sum(x*y for x,y in zip(A.forms[j],pt)))
                strict &= all(gains[i]<gains[j] for i in range(m) if i!=j)
            if min(sig)<=0<=max(sig):
                strict=False
            assert strict==result.strict
            if strict:
                passed+=1
            else:
                U=Problem(H,add(P.y,result.shift),Z,P.l)
                assert reference(U,U.Z[j])>=reference(U,U.Z[result.rival])
    print("Label-only strict tests: 240 decisions,",passed,"strict,",240-passed,"verified challenges.")


def run(emit=None):
    if not __debug__:
        raise RuntimeError("run with assertions enabled")
    stability_audit()
    records=[]
    def keep(text,result):
        p,c,r,t = unpack(text)
        assert p.accepts(c,r,t) == result
        records.append((text,result))

    P,c = close()
    assert P.accepts(c,Q(1,2**32)) and not P.accepts(c,Q(1,2**24))
    keep(packet(P,c,Q(1,2**32)),True)
    keep(packet(P,c,Q(1,2**24)),False)
    keep(packet(P,replace(c,j=0)),False)
    keep(packet(P,replace(c,a=Q(0))),False)
    keep(packet(P,replace(c,B=((Q(3),Q(0)),)*2)),False)
    keep(test_corners(),True)
    tiny = (0,55,250,1074)
    for k in tiny:
        s=Q(1,2**k) if k else Q(0)
        P=Problem([[1],[1]],[2,1],[[1,0],[1,s]]+[[0,0]]*6)
        c,counts = audit(P)
        assert c.j==int(k!=0)
        if k==0:
            keep(packet(P,replace(c,j=1,B=(c.B[1],)*2+c.B[2:])),False)
        if k in (0,250,1074):
            assert counts["exact_refits"]==2
        if k==55:
            assert counts["exact_refits"]==0
        keep(packet(P,c),True)
        print("offset", ("2^-"+str(k) if k else "zero"),"winner",c.j,
              "full float",counts["full_float"],"exact refits",counts["exact_refits"])
    try:
        select(P,exact=False)
        raise AssertionError("expected unresolved case")
    except ArithmeticError:
        pass
    for l in (1,Q(1,2**1074),Q(1,10**550),10**400):
        U=Problem([[2,3],[1,2]],[1,2],[[1,0],[1,2]],l)
        cert,_=audit(U)
        assert select(U,float_stage=False)[0].j==cert.j
    for bad in (0,-1,float("inf"),float("nan")):
        try:
            Problem([[0]],[0],[[0]],bad)
            raise AssertionError("invalid penalty accepted")
        except (ValueError,OverflowError):
            pass
    rng=random.Random(1307)
    total=0
    for k in range(128):
        n,p,m = rng.randrange(1,7),rng.randrange(0,5),rng.randrange(1,9)
        def nums(q):
            return [Q(rng.randrange(-9,10),rng.randrange(1,6)) for _ in range(q)]
        H = [nums(p) for _ in range(n)]
        if p>1 and k%3==0:
            for row in H:
                row[-1]=row[0]
        y = nums(n) if k%11 else [0]*n
        Z = [list(map(abs,nums(n))) for _ in range(m)]
        if k%5==0:
            Z[-1]=Z[0]
        P=Problem(H,y,Z,Q(1,1+k%7))
        c,counts=audit(P)
        total+=P.m
        if k<15:
            r=P.label_radius(c,18)
            assert P.accepts(c,r) and (r==1 or not P.accepts(c,r+Q(1,2**18)))
            keep(packet(P,c,r),True)
            if P.m>1:
                keep(packet(P,c,2**20),False)
    print("Independent rational sample-space comparisons: 128 pools,",total,"candidates.")
    print("Extreme penalties, invalid inputs, zero features, duplicated columns and ties passed.")
    if emit is not None:
        out=Path(emit)
        for good,name in [(True,"accepted"),(False,"rejected")]:
            lines=[s for s,b in records if b==good]
            (out/(name+".txt")).write_bytes(('\n'.join(lines)+'\n').encode())
    print("Cross-check cases:",sum(b for s,b in records),"accept,",sum(not b for s,b in records),"reject.")


if __name__=="__main__":
    import sys
    run(sys.argv[1] if len(sys.argv)>1 else None)
