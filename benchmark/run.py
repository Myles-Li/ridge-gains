from time import perf_counter,process_time
start=perf_counter()
cpu=process_time()
from engine import (out,source,f,make,path,modes,np,pd,precise,psutil,activate,fit)
from threadpoolctl import threadpool_info,threadpool_limits
import scipy,sys,hashlib
names=['concrete','wine','power','bike']
configs=[(i,128,1.) for i in range(60,64)]+[(64,32,.1),(65,32,10.)]
def trial(a,name,seed,h,lam,reps=3):
    X,y,H,pools,V,w,Hv=make(a,name,seed,h)
    rng=np.random.default_rng(seed+500)
    first={}
    times={k:[] for k in modes}
    for rep in range(reps+1):
        for mode in rng.permutation(modes):
            hist=path(X,y,H,pools,mode,lam)
            if rep:
                assert [x[0] for x in first[mode]]==[x[0] for x in hist]
                times[mode].append([x[-1] for x in hist])
            else: first[mode]=hist
    for mode in precise:
        assert all(x[0]==y0[0] and np.array_equal(x[1],y0[1]) for x,y0 in zip(first[mode],first['full'])),mode
    rows=[]
    for mode in modes:
        U,T=Hv,H
        elapsed=np.array(times[mode])
        for k,(j,b,stats,_) in enumerate(first[mode]):
            if k:
                W,off=pools[k-1]
                U=np.column_stack((U,np.maximum(V@W[:,j]+off[j],0)))
                T=np.column_stack((T,activate(X,W,off)[j]))
            if k==8: assert np.allclose(fit(T,y,lam)[1],b,rtol=1e-7,atol=1e-8)
            rows.append(dict(name=name,seed=seed,h=h,lam=lam,n=len(y),p=T.shape[1],m=256,mode=mode,step=k,
                j=j,ms=np.median(elapsed[:,k]),mse=np.mean((U@b-w)**2),obj=np.sum((y-T@b)**2)+lam*(b@b),
                **stats,**{f'ms{i}':dt for i,dt in enumerate(elapsed[:,k])}))
    return rows
if __name__=='__main__':
    out.mkdir(exist_ok=True)
    print(sys.version,np.__version__,pd.__version__,scipy.__version__,psutil.Process().nice(),flush=True)
    with threadpool_limits(1):
        print([(d['internal_api'],d['num_threads'],d['version']) for d in threadpool_info()])
        result=[]
        for name in names:
            a=f.read(name)
            print(name,hashlib.sha256((source/'data'/(name+'.zip')).read_bytes()).hexdigest(),flush=True)
            for seed,h,lam in configs:
                result.extend(trial(a,name,seed,h,lam))
                pd.DataFrame(result).to_csv(out/'paths.csv',index=False)
            print(name,'completed',round(perf_counter()-start,2),flush=True)
    print('wall, cpu, peak working set MiB',perf_counter()-start,process_time()-cpu,psutil.Process().memory_info().peak_wset/2**20)
