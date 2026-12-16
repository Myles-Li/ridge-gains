"""Exact arithmetic and adversarial checks for the review draft. Reads previous CSVs only."""
from fractions import Fraction as F
from pathlib import Path
from statistics import median
from collections import defaultdict
import csv, os, sys
os.environ.update(OPENBLAS_NUM_THREADS="1",MKL_NUM_THREADS="1",OMP_NUM_THREADS="1")
sys.dont_write_bytecode=True
import sympy as s
from sympy import Matrix as Mat, Rational as Q
ROOT=Path(__file__).resolve().parents[1]

def table():
    paths=ROOT/'benchmark'/'paths.csv'
    histories=defaultdict(lambda:defaultdict(dict))
    with paths.open(encoding="utf-8-sig",newline='') as f:
        for row in csv.DictReader(f):
            if int(row['h'])!=128: continue
            assert int(row['m'])==256 and F(row['lam'])==1
            hist=histories[row['name'],row['seed']][row['mode']]
            step=int(row['step'])
            assert step not in hist
            duration=median([F(row['ms'+str(i)]) for i in range(3)])
            assert duration==F(row['ms'])
            hist[step]=(duration,F(row['mse']),row['j'])
    assert len(histories)==16
    roster=['best','simple','frozen','top8']
    times={mo:[] for mo in roster}
    outcome={mo:[0,0,0] for mo in roster}
    for data in histories.values():
        ref=min(('block','full'),key=lambda mo:data[mo][8][0])
        cap=data['frozen'][8][0]
        def replay(mo):
            last=max(t for t,(spent,_,_) in data[mo].items() if spent<=cap)
            return data[mo][last][1]
        for k in range(1,9):
            assert len({data[mo][k][2] for mo in ['block','full','simple','reuse']})==1
        for key in roster:
            mo=ref if key=='best' else key
            times[key].append(data['reuse'][8][0]/data[mo][8][0])
            diff=replay(mo)-replay('reuse')
            outcome[key][0 if diff>0 else 1 if diff==0 else 2]+=1
    for mo in roster:
        print('reuse /',mo,format(float(median(times[mo])),'.6f'),'budget W/T/L',outcome[mo])
    assert [round(float(median(times[mo])),3) for mo in roster]==[.730,.932,1.590,1.408]
    assert outcome['simple']==[3,10,3]
    assert [outcome[mo] for mo in ('best','frozen','top8')]==[[11,0,5],[10,0,6],[7,0,9]]

def checks():
    r=[1,1,F(1,3)]
    scores=[]
    for z in [[0,1,0],[0,F(4,5),F(3,5)],[F(11,10),0,0]]:
        g=sum(a*b for a,b in zip(r,z))**2/(1+sum(a*a for a in z)-F(sum(z)**2,4))
        scores.append(g)
    assert scores==[F(4,7),F(100,151),F(484,763)]
    print('example:',scores)
    # For N>=240 all nonconstant majorants below are decreasing in N.
    N=240
    tau=F(1,10000*N**4)
    eta=tau/1000
    assert F(15,100)+F(1,20*48)+7*tau/40<F(16,100)
    assert F(7,40)-F(1,8)>F(1,1000)
    assert (8*(F(7,40)+F(1,1000)))**2<2
    assert F(7,40)+F(1,1000)<1 and 400*tau<=1 and 16*N*tau<=1
    assert F(41,10000)+12*N*tau<F(1,100)
    assert 2-4*F(1,100)-4*tau>8*N*tau
    assert F(1,200)+4*tau<F(1,100)
    assert (2-F(1,50))**2>3 and (3+F(1,50)**2-2)>0
    assert (1+F(1,50)**2)**2>4*3*F(1,50)**2 # (sqrt(3)-0.02)^2>2
    assert (1+eta)**2<2 and 8+2+tau**2<12
    assert F(5,N)<F(9,320)<F(9,256)<F(1,12)
    t,a=s.symbols('t a',real=True)
    block=[(3-t)/2+a]+[(1+t)/2+a]*3
    assert s.expand(3*block[0]+sum(block[1:]))==6+6*a
    assert s.expand(sum(x**2 for x in block).subs(a,0))==3+t**2
    # Label upper bound, tags, interior, dispersion and known opponent.
    assert F(5,8)+2+F(1,4)+F(7,40)==F(305,100)
    assert F(1,2)+F(6,40)==F(65,100)
    print('positive residual: energy and inner product identities, margins and dominance inequalities OK')

def pencil(B,Q0,g,mu0,rad2,idx=None):
    # Build the polynomial verification map from row indices, never use
    # floating-point eigensolvers or a symbolic inverse of F.
    n=B.rows
    mu,alpha=s.symbols('mu alpha',real=True)
    F0=Q0-mu*B
    actual=F0.subs(mu,mu0)
    I=list(actual.T.rref()[1])
    E=F0.extract(I,list(range(n)))
    W=B.row_join(E.T).col_join(E.row_join(s.zeros(len(I))))
    r=W.rows
    den=s.expand(W.det())
    assert den.subs(mu,mu0)!=0
    def cramer(rhs):
        a=[]
        for i in range(n):
            z=W.copy()
            z[:,i]=rhs
            a.append(s.expand(z.det()))
        return Mat(a)
    v=cramer(Mat([0]*n+[-g[i] for i in I]))
    u=s.zeros(n,1)
    if len(I)<n:
        if idx is None:
            idx=next(j for j in range(n) if E.subs(mu,mu0).col_join(s.eye(n)[j,:]).rank()>len(I))
        u=cramer(s.eye(r)[:,idx])
        assert u.subs(mu,mu0)!=s.zeros(n,1)
    rat=v+alpha*u
    eq=s.expand((rat.T*B*rat)[0]-den**2*rad2)
    score=s.expand((rat.T*Q0*rat)[0]+2*den*(g.T*rat)[0])
    for poly in (eq,score):
        pp=s.Poly(poly,mu,alpha)
        assert pp.degree(mu)<=4*n and pp.degree(alpha)<=2
    def sub(z): return s.simplify(z.subs(mu,mu0)/den.subs(mu,mu0))
    assert s.simplify(actual*sub(v)+g)==s.zeros(n,1)
    assert s.simplify(actual*sub(u))==s.zeros(n,1)
    assert s.simplify((sub(v).T*B*sub(u))[0])==0
    aeq=s.simplify(eq.subs(mu,mu0))
    vals=[0] if len(I)==n else s.solve(aeq,alpha)
    pts=[s.simplify(sub(rat).subs(alpha,k)) for k in vals]
    assert pts
    for point in pts: assert s.simplify((point.T*B*point)[0]-rad2)==0
    obj=[s.simplify((point.T*Q0*point+2*g.T*point)[0]) for point in pts]
    assert all(s.simplify(t-obj[0])==0 for t in obj)
    return pts

def stationary():
    I=s.eye(2)
    # Nonsingular and rational.
    assert pencil(I,s.diag(4,5),Mat([-3,-8]),1,5)==[Mat([1,2])]
    # Zero rank, two independent null directions. All points minimize.
    assert len(pencil(I,2*I,Mat([0,0]),2,1))==2
    # Exactly one of the two antipodal points satisfies x[0] < 0.
    pts=pencil(I,s.diag(1,2),Mat([0,-1]),1,2)
    assert {p[0] for p in pts}=={-1,1} and sum(int(bool(p[0]<0)) for p in pts)==1
    # Tangent, singular, center on sphere.
    assert pencil(I,s.diag(1,2),Mat([0,-1]),1,1)==[Mat([0,1])]
    # Irrational singular multiplier and irrational witnesses.
    pts=pencil(I,Mat([[2,1],[1,4]]),Mat([0,0]),3-s.sqrt(2),1)
    assert len(pts)==2
    # A connected optimum circle, but both chosen representatives violate x1<=-1/2.
    outside=pencil(s.eye(3),s.diag(1,1,2),s.zeros(3,1),1,1,1)
    assert all(x[0]==0 for x in outside)
    # The maximally active face fixes x1=-1/2. Both remaining solutions work.
    inside=pencil(I,s.diag(1,2),Mat([0,0]),1,Q(3,4))
    assert all(s.simplify(v[0]**2-Q(3,4))==0 and v[1]==0 for v in inside)
    # Non-diagonal positive definite metric, translated center.
    B=Mat([[2,1,0],[1,3,1],[0,1,2]])
    assert len(pencil(B,B+s.diag(0,0,1),Mat([0,0,-1]),1,4))==2
    print('stationarity: 8 bordered systems incl. rank 0, tangent, disconnected pair, irrational multiplier, active face and dense B passed')

if __name__=='__main__':
    if not __debug__: raise RuntimeError('Assertions must be enabled')
    checks()
    stationary()
    table()
