"""Independent, local, one-process audit. Only the scalar implementation under test is imported."""
from fractions import Fraction as F
from itertools import combinations, product
from functools import lru_cache
from decimal import Decimal as D, getcontext
from pathlib import Path
import sys,random
sys.dont_write_bytecode=True
sys.path.insert(0,str(Path(__file__).resolve().parent))
from sharp import support
from intercept import Intercept
getcontext().prec=80
rng=random.Random(67281)

def dot(a,b):
    assert len(a)==len(b)
    return sum((x*y for x,y in zip(a,b)),F(0))
def solve(A,b):
    M=[[F(x) for x in u]+[F(y)] for u,y in zip(A,b)]
    n=len(M)
    for i in range(n):
        for j in range(i+1,n):
            c=M[j][i]/M[i][i]
            for k in range(i,n+1): M[j][k]-=c*M[i][k]
    x=[F(0)]*n
    for i in reversed(range(n)):
        x[i]=(M[i][-1]-dot(M[i][:-1],x))/M[i][i]
    return x
def loss(H,y):
    cols=list(zip(*H))
    B=[[dot(a,b)+int(i==j) for j,b in enumerate(cols)] for i,a in enumerate(cols)]
    w=solve(B,[dot(a,y) for a in cols])
    v=[c-dot(row,w) for c,row in zip(y,H)]
    return dot(v,v)+dot(w,w)
def gain(H,y,z):
    return loss(H,y)-loss([list(u)+[v] for u,v in zip(H,z)],y)
def target(H,r):
    u=[dot(col,r) for col in zip(*H)]
    return [dot(row,u)+v for row,v in zip(H,r)]

def decimal(x):
    return D(x.numerator)/D(x.denominator)
def scalar():
    # Search every relative face of the orthant. For constant objective on
    # a positive dimensional face, either the full sphere stays inside or
    # the same score is obtained on the boundary. Try a single diameter.
    def enum(a,b,c,R):
        best=None
        if not R: return D(0) if not c else None
        for k in range(1,len(b)+1):
            for ids in combinations(range(len(b)),k):
                u=[a[i] for i in ids]
                v=[b[i] for i in ids]
                B=dot(v,v)
                if B*R<c*c: continue
                p=[c*j/(B or F(1)) for j in v]
                rad=R-dot(p,p)
                if rad==0:
                    if min(p)<0: continue
                    val=decimal(dot(u,p))
                    if best is None or val>best: best=val
                    continue
                def projection(t):
                    return [i-j*dot(t,v)/(B or F(1)) for i,j in zip(t,v)]
                d=projection(u)
                if not any(d):
                    for j in range(k):
                        d=projection([int(l==j) for l in range(k)])
                        if any(d): break
                if not any(d): continue
                for pm in (1,-1):
                    t=pm*decimal(rad/dot(d,d)).sqrt()
                    if all(decimal(i)+t*decimal(j)>=-D('1e-65') for i,j in zip(p,d)):
                        val=decimal(dot(u,p))+t*decimal(dot(d,u))
                        if best is None or val>best: best=val
        return best
    err=D(0)
    totals={}
    for i in range(680):
        n=rng.randrange(1,7)
        def vec(): return [F(rng.randint(-4,4),rng.randint(1,6)) for j in range(n)]
        b=vec() if i%14 else [F(0)]*n
        a=vec() if i%9 else [-3*j for j in b]
        z=list(map(abs,vec()))
        c=dot(b,z) if i%5 else F(rng.randint(-3,3))
        R=dot(z,z)
        for u in [a,[F(1)]*n]:
            val=enum(u,b,c,R)
            try: ans,tag=support(u,b,c,R)
            except ValueError:
                assert val is None
                totals['infeasible']=totals.get('infeasible',0)+1
                continue
            def read(h): return decimal(h[0])+decimal(h[1])*decimal(h[2]).sqrt()
            assert val is not None
            err=max(err,abs(val-read(ans)))
            if u==[1]*n: err=max(err,abs(val-read(Intercept(b).support(c,R))))
            totals[tag]=totals.get(tag,0)+1
    assert err<D('1e-64')
    print('scalar 80-digit independent face test',totals,'max error',err,flush=True)

def graphs():
    cnt=0
    gap=10
    for n in (3,4,5):
        edges=list(combinations(range(n),2))
        for code in (range(2**len(edges)) if n<=4 else rng.sample(range(2**len(edges)),20)):
            G=[v for j,v in enumerate(edges) if (code>>j)&1]
            cols=G+[(i,) for i in range(n) for j in range(n-sum(i in e for e in G))]
            eps=F(1,8*n*n)
            H=[[F(1)]+[eps*(len(e) if i==-1 else int(i in e)) for e in cols] for i in range(-1,n)]
            # Work in sample space only. Build the inverse via independent solves.
            M=[[dot(x,y)+int(i==j) for j,y in enumerate(H)] for i,x in enumerate(H)]
            P=[solve(M,[int(i==j) for j in range(n+1)]) for i in range(n+1)]
            for k in range(2,n+1):
                start=F(2*k,n)
                cut=1+start**2+k-(start+k)**2/(n+2)-eps**2*(n*k+k*(k-1)-F(1,2))
                for ids in combinations(range(n),k):
                    x=[start]+[F(int(j in ids)) for j in range(n)]
                    d=1+dot(x,[dot(u,x) for u in P])
                    clique=all(t in G for t in combinations(ids,2))
                    assert (d<cut)==clique
                    assert F(1,2)<cut-(d-1)<2
                    gap=min(gap,abs(cut-d)/eps**2)
                    cnt+=1
    assert gap>F(1,4)
    print('original clique reduction, exact sample-space solves',cnt,'indicator tests, min gap/eps^2',float(gap),flush=True)

def game(q,m):
    # Enumerate all hidden pools. Compute optimal adaptive deterministic cost by recursion.
    states=list(product([(i,j) for i in range(q) for j in range(2)],repeat=m))
    wins=[next((i+1 for i,(_,hi) in enumerate(state) if hi),0) for state in states]
    questions=[]
    for col,entry in product(range(m),range(2*q)):
        answer=[]
        for state in states:
            i,hi=state[col]
            answer.append(0 if entry//2!=i else ((4,3) if hi else (5,0))[entry%2])
        questions.append(answer)
    @lru_cache(None)
    def value(ids):
        if len(set(wins[i] for i in ids))==1: return 0
        best=2*q*m
        for answers in questions:
            splits={}
            for i in ids: splits.setdefault(answers[i],[]).append(i)
            if len(splits)>1:
                best=min(best,1+max(value(tuple(v)) for v in splits.values()))
        return best
    n=2*q+1
    H=[[1] for _ in range(n)]
    y=target(H,[F(1)]+[1,F(1,3)]*q)
    A=1+F(1,4*(n+1))
    champion=gain(H,y,[A]+[0]*(n-1))
    for j in range(q):
        for hi in [0,1]:
            a,b=(F(4,5),F(3,5)) if hi else (1,0)
            l=2*j+1
            W=(b-a+2+4*l,-2)
            bias=a-l*(b-a+2)-2*l*l
            z=[max(0,bias+dot(W,(i,i*i))) for i in range(n)]
            assert dot(z,z)==1 and (gain(H,y,z)>champion)==bool(hi)
    cost=value(tuple(range(len(states))))
    assert cost==q*m
    print('exact minimax q,m,cost',q,m,cost)

if __name__=='__main__':
    scalar()
    graphs()
    for q,m in [(1,3),(2,2),(3,2),(2,3)]: game(q,m)
