"""Test the strengthened construction with exact rational arithmetic and direct losses."""
from recheck import F,rng,dot,gain,target,product

def problem(clauses,d):
    k=d+1
    M=8+4*k+len(clauses)
    N=5*M
    assert M>=48
    delta=F(1,8*N)
    tau=F(1,10000*N**4)
    eta=tau/1000
    c=delta*(2+6*M)+7*tau/40
    R=4*M+F(4,k)+tau**2
    # coordinates u, s[0:k], a,e, two free weights
    X=[]
    r=[]
    def add(res,constant,terms=(),tag=False):
        x=[F(0)]*(k+5)
        x[0]=constant-1
        for j,v in terms: x[j]+=v
        if tag: x[-3]=F(len(X)+1,N+1)
        X.append(x)
        r.append(res)
    add(F(1,4)-c,1)
    add(F(3,8),2)
    for i,v in product([-4,-3],[-1,1]): add(F(1,2),0,[(i,v)])
    for i in [-2,-1]: add(F(1,8),0,[(i,1)])
    for i,v in product(range(1,k+1),[-1,1]): add(delta,-1,[(i,v)],True)
    for clause in clauses:
        add(delta,-2,[(k,1)]+[(abs(v),-1 if v>0 else 1) for v in clause],True)
    end=len(X)
    for i,v in product(range(1,k+1),[-1,1]): add(delta,F(1,k),[(i,F(v,k))],True)
    for i in range(M):
        for j in range(4):
            add(delta*(1 if j else 3),F(1,2) if j else F(3,2),[(k,F(1,2) if j else -F(1,2)),(-4,1)],True)
    assert len(X)==len(set(map(tuple,X)))==N
    assert max(abs(v) for row in X for v in row)<=3
    H=[[1,max(0,row[-4])] for row in X]
    y=target(H,r)
    assert min(y)>0 and max(y)<5 and min(r)>=delta and max(r)<=F(1,2)
    assert F(15,100)<c<F(16,100)
    comp=gain(H,y,[max(0,x[0]-F(1,2)) for x in X])
    assert F(9,320)<=comp<=F(9,256)
    def make(w,t,p1,p2,a=0,e=0):
        v=[1,*w,t,a,e,p1,p2]
        return [max(0,1+dot(row,v)) for row in X]
    def stats(z): return (dot(z[2:],r[2:]),dot(z[2:],z[2:]))
    def fitcheck(z): return gain(H,y,z)
    # Two rational Pythagorean pairs on opposite sides of the target.
    lower=make([-1]*d,-1,tau,0)
    higher=make([-1]*d,-1,20*tau/29,21*tau/29)
    assert stats(lower)[0]<c-eta<c+eta<stats(higher)[0]
    assert stats(higher)[1]==stats(lower)[1]==R
    sat=False
    for w in product((-1,1),repeat=d):
        ok=all(any(w[abs(i)-1]*i>0 for i in clause) for clause in clauses)
        sat|=ok
        for t in (-1,1):
            z=make(w,t,3*tau/5,4*tau/5)
            good=stats(z)==(c,R)
            assert good==(t==-1 or ok)
            if not good: z[8:end]=[0]*(end-8)
            assert stats(z)==(c,R) and dot(r,z)==1
            g=fitcheck(z)
            if t==-1: assert g<F(1,M)<comp
            else: assert g>=F(1,12)>comp
    # Not a proof of robustness. Deliberately perturb the switch and the tag.
    tiny=eta/(100*N)
    z=make([-1]*d,-1+tiny,3*tau/5,4*tau/5,tiny,-tiny)
    u,v=stats(z)
    assert abs(u-c)<=eta and abs(v-R)<=eta and fitcheck(z)<F(1,M)
    return sat

if __name__=='__main__':
    results=[]
    for d in [1,2,3]:
        for j in range(3):
            clauses=[[rng.choice((-1,1))*rng.randint(1,d) for _ in range(3)] for _ in range(34+j)]
            if j==0: clauses=[[1,1,1]]*34
            if j==1: clauses=[[1,1,1],[-1,-1,-1]]*17
            results.append(problem(clauses,d))
    print('positive-residual instances',len(results),'SAT',sum(results),'UNSAT',len(results)-sum(results))
    print('bounded labels, distinct inputs, exact inner-product bracketing, prescribed summaries, threshold, false relaxed winners and small perturbations passed')
