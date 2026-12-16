"""Exact rational inputs. A value (u,v,w) denotes u+v*sqrt(w).
No binary floating point comparisons. Use Fraction or ints for decimal input.
"""
from fractions import Fraction as F
from itertools import combinations
from math import sqrt

def sign(x):
    return (x>0)-(x<0)

def root_sign(u,v,w):
    if not v or not w: return sign(u)
    if not u or sign(u)==sign(v): return sign(v)
    return sign(u)*sign(u*u-v*v*w)

def cmp(x,y):
    a,b,c=x
    d,e,f=y
    a-=d
    h=root_sign(a,b,c)
    z=sign(e) if f else 0
    if not h or not z or h!=z: return sign(h-z)
    return h*root_sign(a*a+b*b*c-e*e*f,2*a*b,c)

def approx(x):
    a,b,c=x
    return float(a)+float(b)*sqrt(float(c))

def point(u):
    return (F(u),F(0),F(0))

def shift(x,d):
    return (x[0]+d,*x[1:])

def peak(a,R):
    assert a
    return (F(0),F(1),R*sum(i*i for i in a if i>0)) if max(a)>0 else (F(0),max(a),R)

def feasible(b,c,R):
    if R<=0: return R==0 and c==0
    return bool(b) and cmp(peak(b,R),point(c))>=0 and cmp(peak([-t for t in b],R),point(-c))>=0

def pairs(a,b,c,R):
    best=None
    def offer(z):
        nonlocal best
        if best is None or cmp(z,best)>0: best=z
    for i,bi in enumerate(b):
        if root_sign(-c,bi,R)==0: offer((F(0),a[i],R))
    for i,j in combinations(range(len(b)),2):
        u,v=b[i],b[j]
        B=u*u+v*v
        h=R*B-c*c
        if h<0: continue
        if not B:
            offer(peak([a[i],a[j]],R))
            continue
        for s in (-1,1):
            if min(root_sign(c*u,-s*v,h),root_sign(c*v,s*u,h))>=0:
                offer((c*(a[i]*u+a[j]*v)/B,s*(a[j]*u-a[i]*v)/B,h))
    assert best is not None
    return best

def support(a,b,c,R):
    """Return exact maximum and solution branch."""
    a,b,c,R=list(map(F,a)),list(map(F,b)),F(c),F(R)
    if len(a)!=len(b) or not feasible(b,c,R): raise ValueError('inconsistent summary')
    if R==0: return point(0),'zero'
    if c<0: b,c=[-v for v in b],-c
    Bp=sum(t*t for t in b if t>0)
    if c and c*c==R*Bp:
        return point(c*sum(u*v for u,v in zip(a,b) if v>0)/Bp),'endpoint'
    groups={}
    A=B=J=F(0)
    for u,v in zip(a,b):
        if v: groups.setdefault(u/v,[]).append((u,v))
        if v>0 or (not v and u>0):
            A+=u*u
            B+=v*v
            J+=u*v
    def flat(t):
        E=[v for u,v in zip(a,b) if u==t*v]
        if feasible(E,c,R): return point(t*c),'face'
        return pairs(a,b,c,R),'gap'
    if c==0 and B==0:
        if A: return (F(0),F(1),R*A),'constant'
        return flat(min(groups,default=F(0))-1)
    # Leftmost derivative is now strictly negative. Scan to first crossing.
    for t in sorted(groups):
        W=A-2*t*J+t*t*B
        group=groups[t]
        if W:
            dl=dr=root_sign(t*B-J,c,W/R)
        else:
            bp=sum(v*v for _,v in group if v>0)
            bn=sum(v*v for _,v in group if v<0)
            dl=root_sign(c,-1,R*bp)
            dr=root_sign(c,1,R*bn)
        if dl>0:
            assert B>0 and R*B>=c*c and A*B>=J*J
            return (c*J/B,F(1),(R-c*c/B)*(A-J*J/B)),'interior'
        if dr>=0:
            if not W: return flat(t)
            return (t*c,F(1),R*W),'knot'
        for u,v in group:
            s=-sign(v)
            A+=s*u*u
            B+=s*v*v
            J+=s*u*v
    assert B>0 and R*B>=c*c and A*B>=J*J
    return (c*J/B,F(1),(R-c*c/B)*(A-J*J/B)),'interior'

def min_den(hs,zs,a,b,c,R,lam):
    if lam<=0 or len(hs)!=len(zs): raise ValueError
    hs,zs,a=list(map(F,hs)),list(map(F,zs)),list(map(F,a))
    d=sum(u*v for u,v in zip(hs,zs))
    x=shift(support(a,b,c,R)[0],d)
    y=shift(support([-i for i in a],b,c,R)[0],-d)
    u,v,w=x if cmp(x,y)>=0 else y
    A=F(lam)+sum(i*i for i in hs+a)
    K=F(lam)+F(R)+sum(i*i for i in zs)
    return (K-(u*u+v*v*w)/A,-2*u*v/A,w)

def discard(Dmin,C,champion_score,champion_id,candidate_id):
    s=F(champion_score)
    delta=cmp(tuple([Dmin[0]*s,Dmin[1]*s,Dmin[2]]),point(F(C)**2))
    return delta>0 or (delta==0 and candidate_id>champion_id)
