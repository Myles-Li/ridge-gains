"""One-step refit vs frozen selection. No server, no credentials. See report for scope."""
import os
for key in ['OPENBLAS_NUM_THREADS','MKL_NUM_THREADS','OMP_NUM_THREADS','NUMEXPR_NUM_THREADS','BLIS_NUM_THREADS']:
    os.environ[key]='1'
import sys, zipfile, io, platform
from pathlib import Path
root=Path(__file__).resolve().parent

import pandas as pd
import numpy as np
import scipy
from scipy.linalg import cholesky, solve_triangular
from threadpoolctl import threadpool_limits
from time import perf_counter_ns
from statistics import median
def read(name, directory=None):
    directory = root/'data' if directory is None else Path(directory)
    with zipfile.ZipFile(directory/(name+'.zip')) as z:
        if name=='wine':
            t=pd.read_csv(z.open('winequality-white.csv'),sep=';')
        if name=='bike':
            t=pd.read_csv(z.open('hour.csv')).drop(columns=['instant','dteday','casual','registered'])
        if name=='power':
            t=pd.read_excel(io.BytesIO(z.read('CCPP/Folds5x2_pp.xlsx')),sheet_name=0)
        if name=='concrete':
            t=pd.read_excel(io.BytesIO(z.read('Concrete_Data.xls')),engine='xlrd')
    a=t.to_numpy(dtype=float)
    assert np.isfinite(a).all()
    return a
def data(a,name,seed,ncap=4096):
    rng=np.random.default_rng(seed)
    n=int(.8*len(a))
    if name=='bike':
        itrain=rng.permutation(n)[:ncap]
        itest=np.arange(n,len(a))
    else:
        ids=rng.permutation(len(a))
        itrain,itest=ids[:min(ncap,n)],ids[n:]
    t=a[itrain]
    def std(x):return (x-t.mean(0))/np.maximum(t.std(0),1e-10)
    train,test=std(t),std(a[itest])
    return np.ascontiguousarray(train[:,:-1]),np.ascontiguousarray(train[:,-1]),np.ascontiguousarray(test[:,:-1]),np.ascontiguousarray(test[:,-1])
def draw(rng,d,m):
    W=rng.standard_normal((d,m))
    return W/np.linalg.norm(W,axis=0),rng.uniform(-1.,1.,size=m)
def relu(X,wb):
    W,b=wb
    z=X@W
    z+=b
    np.maximum(z,0,out=z)
    return z
def norm2(Z):return np.einsum('ij,ij->j',Z,Z)
def factor(H,lam):
    return cholesky(H.T@H+lam*np.eye(H.shape[1]),lower=True,check_finite=False)
def fit(H,y,lam):
    L=factor(H,lam)
    v=solve_triangular(L,H.T@y,lower=True,check_finite=False)
    beta=solve_triangular(L.T,v,lower=False,check_finite=False)
    return L,beta,y-H@beta
