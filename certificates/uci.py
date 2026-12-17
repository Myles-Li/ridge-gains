"""Optional CPU-only stored-input trials. Raw data and real-data packets stay local."""
from pathlib import Path
import argparse
import csv
import hashlib
import os
import sys
from time import perf_counter
from checker import Q, Problem, dot, vec
from propose import select
from packet import packet

for k in ('OMP_NUM_THREADS','OPENBLAS_NUM_THREADS','MKL_NUM_THREADS','BLIS_NUM_THREADS','NUMEXPR_NUM_THREADS'):
    os.environ[k]='1'
os.environ['CUDA_VISIBLE_DEVICES']='-1'
parser=argparse.ArgumentParser()
parser.add_argument('archives', type=Path, help="directory with the four UCI zip files")
parser.add_argument('--packets', type=Path, help="optional local file containing training rows")
args=parser.parse_args()
bench = Path(__file__).resolve().parents[1]/'benchmark'
sys.path.insert(0,str(bench))
import refit as f
from refit import np

def trial(data,name,seed):
    X,y,*_=f.data(data,name,seed,ncap=96)
    H=np.column_stack((np.ones(len(y)),X))
    rng=np.random.default_rng(98000+seed)
    W,b=f.draw(rng,X.shape[1],16)
    Z=f.relu(X,(W,b)).T
    P=Problem(H.tolist(), y.tolist(), Z.tolist(),1)
    start=perf_counter()
    cert,counts=select(P)
    seconds=perf_counter()-start
    start=perf_counter()
    def augmented_cost(z):
        A=np.column_stack((H,z))
        v=np.linalg.solve(A.T@A+np.eye(A.shape[1]),A.T@y)
        e=y-A@v
        return e@e+v@v
    ordinary=int(np.argmin([augmented_cost(z) for z in Z]))
    elapsed=perf_counter()-start
    # Ground truth for each ReLU relative to the stored standardized X, W and bias.
    t=[]
    for z,w,bias in zip(P.Z,W.T.tolist(),b.tolist(),strict=True):
        weights=(Q(bias),)+vec(w)
        t.append(max(abs(max(Q(0),dot(h,weights))-a) for h,a in zip(P.H,z,strict=True)))
    r=Q(1,2**20)
    ok=P.accepts(cert,r,t)
    if args.packets:
        if not ok:
            raise ArithmeticError("requested box not certified")
        with args.packets.open("a",encoding="ascii",newline="\n") as dst:
            print(packet(P,cert,r,t),file=dst)
    return [name,seed,P.n,P.p,P.m,cert.j,ordinary,counts['prefix_skips'],
            counts['full_float'],counts['exact_refits'],int(ok),f'{float(max(t)):.8g}',
            f'{float(P.label_radius(cert)):.8g}',f'{seconds:.6f}',f'{elapsed:.6f}']

if __name__=='__main__':
    if args.packets:
        with args.packets.open("x",encoding="ascii"):
            pass
    f.root = args.archives.resolve().parent
    if f.root/'data' != args.archives.resolve():
        raise ValueError("the archive directory must be named data")
    protocol = (bench/'PROTOCOL.md').read_text(encoding='utf-8')
    out=csv.writer(sys.stdout,lineterminator="\n")
    out.writerow("dataset seed n p m certified float_index skips full_float exact joint_ok max_z_error label_radius select_s float_s".split())
    for name in ('concrete','wine','power','bike'):
        digest=hashlib.sha256((args.archives/(name+'.zip')).read_bytes()).hexdigest()
        if digest not in next(s for s in protocol.splitlines() if name+'.zip' in s):
            raise ValueError("unrecognized archive")
        data=f.read(name)
        for seed in range(60,64):
            out.writerow(trial(data,name,seed))
            sys.stdout.flush()
