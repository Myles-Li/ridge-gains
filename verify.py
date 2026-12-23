"""Verify the archived evidence offline. The timed benchmark is separate."""
from pathlib import Path
import csv, hashlib, os, re, subprocess, sys

ROOT=Path(__file__).resolve().parent
CHECKS=ROOT/"verification"
DATA=ROOT/"benchmark"/"paths.csv"
EXPECTED="992336959a6ab500456f7344a309d046a35a3f7d6baa26e5d60e156aa86321b7"

def check_source():
    src=(ROOT/"paper.tex").read_text(encoding="utf-8")
    assert not re.search(r'[\u3400-\u9fff]',src)
    assert not re.search(r"<[a-z]+>|#(?:cap|refs|pagebreak|statement|refentry)\b",src)
    assert src.count(r"\author{}")==1 and r"pdfauthor={}" in src
    assert re.findall(r"\\author\{([^}]*)\}",src)==[""]
    assert r"\usepackage[preprint]{jmlr2e}" in src
    labels=re.findall(r"\\label\{([^}]+)\}",src)
    assert len(labels)==len(set(labels))
    assert set(re.findall(r"\\ref\{([^}]+)\}",src)) <= set(labels)
    refs=re.findall(r"\\bibitem\[.*?\]\{([^}]+)\}",src)
    cited=re.findall(r"\\cite(?:yearpar|p|t)(?:\[.*?\])?\{([^}]+)\}",src)
    assert len(refs)==len(set(refs))==21
    assert {k for group in cited for k in group.split(",")}==set(refs)
    for kind, ids in (("sec", [*range(1,17),"A","B","C"]), ("thm",range(1,7)),
                      ("prop",["B.1","C.1"]), ("tab",range(1,10))):
        assert [key for key in labels if key.startswith(kind+":") and
                (kind!="sec" or "." not in key)]==[f"{kind}:{i}" for i in ids]
    # These figures are derived independently from the archived checkpoint times in audit.py.
    for ratio,wtl in [("0.730","11 / 0 / 5"),("0.932","3 / 10 / 3"),
                      ("1.590","10 / 0 / 6"),("1.408","7 / 0 / 9")]:
        assert f" & {ratio} & {wtl}" + r" \\" in src
    for marker in (r"\eta=1/(10^7 N^4)",r"1/(8N)\le r_i\le 1/2",r"\eta=\tau/1000",
                   r"U_X\ge 1/12",r"U_X\le 5/N",r"4/7 \approx 0.571",
                   r"100/151 \approx 0.662",r"484/763 \approx 0.634"):
        assert marker in src, marker

def verify():
    if not __debug__:
        raise RuntimeError('Do not use Python optimization flags.')
    check_source()
    assert hashlib.sha256(DATA.read_bytes()).hexdigest()==EXPECTED
    with DATA.open(encoding="utf-8-sig",newline="") as f:
        rows=list(csv.DictReader(f))
    primary=[r for r in rows if r["h"]=="128"]
    assert len(primary)==16*9*9
    assert {r["seed"] for r in primary}=={"60","61","62","63"}
    assert all(float(r["lam"])==1 and int(r["m"])==256 for r in primary)
    env=os.environ.copy()
    for key in ["OPENBLAS_NUM_THREADS","MKL_NUM_THREADS","OMP_NUM_THREADS","BLIS_NUM_THREADS","NUMEXPR_NUM_THREADS"]:
        env[key]="1"
    kw={"creationflags":subprocess.BELOW_NORMAL_PRIORITY_CLASS} if os.name=="nt" else {}
    for name in ("audit","positive_test","recheck"):
        print(f"\n--- {name} ---",flush=True)
        test=subprocess.run([sys.executable,"-B","-X","utf8",str(CHECKS/(name+".py"))],
                    cwd=CHECKS,env=env,check=True,encoding="utf-8",stdout=subprocess.PIPE,**kw)
        print(test.stdout.strip(),flush=True)
        expected=(CHECKS/"expected"/(name+".txt")).read_text(encoding="utf-8-sig")
        if test.stdout.strip()!=expected.strip():
            raise RuntimeError(f"{name} differs from its archived transcript.")
    verify_certificates(env,kw)
    print("\n--- Matched CPU and GPU records ---", flush=True)
    subprocess.run([sys.executable,"-B","-X","utf8",str(ROOT/"benchmark"/"gpu"/"report.py")],
                   cwd=ROOT,env=env,check=True,**kw)
    print("\n--- Fixed widths and diagnostic controls ---", flush=True)
    subprocess.run([sys.executable,"-B","-X","utf8",str(ROOT/"benchmark"/"gpu"/"screen_report.py")],
                   cwd=ROOT,env=env,check=True,**kw)
    print("\n--- Checkpoint recovery and stress probes ---", flush=True)
    subprocess.run([sys.executable,"-B","-X","utf8",str(ROOT/"benchmark"/"gpu"/"recovery_report.py")],
                   cwd=ROOT,env=env,check=True,**kw)
    print("\nPASS. Manuscript checks, archived measurements, mathematical tests and certificate replay matched.")


def verify_certificates(env,kw):
    from statistics import median
    folder=ROOT/"certificates"
    evidence=folder/"evidence"
    run=subprocess.run([sys.executable,"-B","-X","utf8","audit.py"],cwd=folder,env=env,
                       check=True,encoding="utf-8",stdout=subprocess.PIPE,**kw)
    assert run.stdout.strip()==(evidence/"check.txt").read_text(encoding="utf-8").strip()
    print(run.stdout.strip())
    for name,verdict,status,count in [("accepted","ACCEPT",0,21),("rejected","REJECT",1,18),("close","ACCEPT",0,1)]:
        p=subprocess.run([sys.executable,"-B","-X","utf8","packet.py",str(evidence/(name+".txt"))],
                         cwd=folder,env=env,encoding="utf-8",stdout=subprocess.PIPE,**kw)
        assert p.returncode==status and p.stdout.splitlines()==[verdict]*count
    with (evidence/"uci.csv").open(encoding="ascii",newline="") as f:
        rows=list(csv.DictReader(f))
    src=(ROOT/"paper.tex").read_text(encoding="utf-8")
    assert len(rows)==16
    for key,label in [("concrete","Concrete"),("wine","White wine"),("power","Power plant"),("bike","Bike sharing")]:
        part=[r for r in rows if r["dataset"]==key]
        assert sorted(int(r["seed"]) for r in part)==[60,61,62,63]
        totals=[sum(int(r[k]) for r in part) for k in ("m","skips","full_float","joint_ok")]
        assert f"{label} & {totals[0]} & {totals[1]} & {totals[2]} & {totals[3]} / 4" + r" \\" in src
    assert all(r["n"]=="96" and r["m"]=="16" and r["exact"]=="0" and r["joint_ok"]=="1"
               and r["certified"]==r["float_index"] for r in rows)
    for k in ("select_s","float_s"):
        assert f"{1000*median(float(r[k]) for r in rows):.2f} ms" in src
    assert (evidence/"uci-lean.txt").read_text().splitlines()==["ACCEPT"]*16
    print("Table 6 replayed. No raw UCI samples were loaded.")

if __name__=="__main__": verify()
