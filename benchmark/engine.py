"""Single CPU thread. Double precision kernels, NOT a certified solver.
Use -B so that no bytecode is written alongside the archived inputs.
"""
import os,sys
from pathlib import Path
sys.dont_write_bytecode=True
for key in ('OMP_NUM_THREADS','OPENBLAS_NUM_THREADS','MKL_NUM_THREADS','BLIS_NUM_THREADS','NUMEXPR_NUM_THREADS'):
    os.environ[key]='1'
import psutil
if sys.platform=='win32': psutil.Process().nice(psutil.BELOW_NORMAL_PRIORITY_CLASS)
here=Path(__file__).resolve().parent
out=here/'rerun'
source=here
sys.path.insert(0,str(source))
import refit as f
from refit import np,pd,fit,factor,solve_triangular,draw,relu
from scipy.linalg import cholesky,cho_solve
from time import perf_counter_ns as tick

modes=('full','block','simple','known','norm','reuse','gate','frozen','top8')
precise=modes[:-2]
def rows(z): return np.einsum('ij,ij->i',z,z)
def white(L,g): return solve_triangular(L,g.T,lower=True,check_finite=False).T
def part(H,z,L,lam):
    w=white(L,H.T@z)
    d=lam+z@z-w@w
    if not (np.isfinite(d) and d>0): raise FloatingPointError('unstable pivot')
    T=np.zeros((len(L)+1,)*2)
    T[:-1,:-1]=L
    T[-1,:-1]=w
    T[-1,-1]=np.sqrt(d)
    return T,w,d
def activate(X,W,b):
    z=W.T@X.T
    z+=b[:,None]
    return np.maximum(z,0,out=z)
def gain(c2,d,L,g):
    den=d-rows(white(L,g))
    if np.any(~(den>0)): raise FloatingPointError('bad denominator')
    return c2/den
def screens(mode,Z,H,r,d,c,L,lam,t,Ls):
    P,G=Z[:,:t],H[:t]
    if Ls is None: Ls=factor(G,lam)
    g=P@G
    W=white(Ls,g)
    k=lam+rows(P)
    lb=k-rows(W)
    if mode in ('known','norm'):
        b=r[t:]
        q=H[t:].T@b
        cT=c-P@r[:t]
        B=b@b
        if B>0:
            w=white(Ls,q)
            lb+=(cT-W@w)**2/(B+w@w)
        if mode=='norm':
            # Signed-tail dual at one extra negative tau. Use the existing factors.
            tau=-.25*t/(len(H)-t)
            As=Ls@Ls.T
            M=As-tau*(L@L.T-As)
            R=d-k
            h=g
            kt=k+tau*R/(1+tau)
            if B>0:
                M+=(1+tau)/B*np.outer(q,q)
                h=g+np.outer(cT/B,q)
                kt+=cT**2/(B*(1+tau))
            val=kt-rows(white(cholesky(M,lower=True,check_finite=False),h))
            lb=np.maximum(lb,val)
    return np.maximum(lb,lam),g

def select(mode,X,pool,H,r,L,lam,Ls=None):
    W,b=pool
    n,p=H.shape
    m=len(b)
    t=max(n//8,1)
    stats=dict(exact=0,live=-1,redo=0,gather_bytes=0,skip=0,near=0,cross_rows=0)
    if mode=='gate':
        if n<1500 or p<96:
            mode='full'
            stats['skip']=1
        else: mode='reuse'
    if mode=='block':
        allg=[]
        high=-np.inf
        for i in range(0,m,64):
            Z=activate(X,W[:,i:i+64],b[i:i+64])
            v=gain((Z@r)**2,lam+rows(Z),L,Z@H)
            a=int(v.argmax())
            if v[a]>high: j,z,high=i+a,Z[a].copy(),v[a]
            allg.append(v)
        g=np.concatenate(allg)
        stats.update(exact=m,cross_rows=m*n)
    else:
        Z=activate(X,W,b)
        c=Z@r
        c2=c*c
        d=lam+rows(Z)
        if mode=='full':
            g=gain(c2,d,L,Z@H)
            stats.update(exact=m,cross_rows=m*n)
        elif mode=='frozen':
            g=c2/d
        elif mode=='top8':
            ids=np.argsort(-c2/d,kind='stable')[:8]
            g=np.full(m,-np.inf)
            g[ids]=gain(c2[ids],d[ids],L,Z[ids]@H)
            stats.update(exact=len(ids),gather_bytes=len(ids)*n*8,cross_rows=len(ids)*n)
        else:
            lb,G=screens(mode,Z,H,r,d,c,L,lam,t,Ls)
            # Bound-based pilots. Never break ties by the order of argpartition.
            ids=np.argpartition(-c2/lb,3)[:4]
            g=np.full(m,-np.inf)
            reuse=mode=='reuse'
            q=t if reuse else 0
            def evaluate(js):
                U=Z[js,q:]@H[q:]
                if reuse: U+=G[js]
                g[js]=gain(c2[js],d[js],L,U)
                stats['exact']+=len(js)
                stats['gather_bytes']+=8*len(js)*(n-q+(p if reuse else 0))
                stats['cross_rows']+=len(js)*(n-q)
            stats['cross_rows']=m*t
            evaluate(ids)
            top=g[ids].max()
            live=c2>=max(0.,top-1e-9*(1+top))*lb
            live[ids]=False
            rest=np.flatnonzero(live)
            stats['live']=len(rest)+4
            if len(rest)>m//2:
                stats['redo']=1
                U=Z[:,q:]@H[q:]
                if reuse: U+=G
                g=gain(c2,d,L,U)
                stats['exact']+=m
                stats['cross_rows']+=m*(n-q)
            elif len(rest): evaluate(rest)
        j=int(g.argmax())
        z=Z[j].copy()
    if not np.isfinite(g[j]): raise FloatingPointError
    top2=np.partition(g,-2)[-2:]
    stats['near']=int(top2[1]-top2[0]<=1e-9*(1+top2[1]))
    return j,z,stats

def make(a,name,seed,h,M=256,steps=8):
    X,y,V,w=f.data(a,name,seed)
    rng=np.random.default_rng(98000+seed)
    old=draw(rng,X.shape[1],h)
    H=np.column_stack((np.ones(len(y)),X,relu(X,old)))
    Hv=np.column_stack((np.ones(len(w)),V,relu(V,old)))
    return X,y,H,[draw(rng,X.shape[1],M) for _ in range(steps)],V,w,Hv

def path(X,y,H,pools,mode,lam):
    start=tick()
    L,beta,r=fit(H,y,lam)
    t=len(y)//8
    cache=mode=='reuse' or (mode=='gate' and len(y)>=1500 and H.shape[1]>=96)
    Ls=factor(H[:t],lam) if cache else None
    hist=[(-1,beta,{},(tick()-start)/1e6)]
    for k,pool in enumerate(pools):
        j,z,stats=select(mode,X,pool,H,r,L,lam,Ls)
        Ll,u,d=part(H,z,L,lam)
        v=(r@z)/d
        beta=np.r_[beta-v*solve_triangular(L.T,u,lower=False,check_finite=False),v]
        if cache and k+1<len(pools): Ls=part(H[:t],z[:t],Ls,lam)[0]
        H=np.column_stack((H,z))
        L=Ll
        r=y-H@beta
        hist.append((j,beta,stats,(tick()-start)/1e6))
    return hist
