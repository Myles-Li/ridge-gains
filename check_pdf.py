"""Structural PDF checks, independent of the mathematical tests. Requires pypdf."""
from pathlib import Path
from pypdf import PdfReader
import re
d=Path(__file__).resolve().parent
r=PdfReader(str(d/"output"/"pdf"/"ridge-gains.pdf"))
s=(d/"ridge-gains.typ").read_text(encoding="utf-8")
assert not r.metadata.author and not getattr(r.xmp_metadata,'dc_creator',None)
assert r.metadata.title==re.search(r'#let title = "([^"]+)"',s).group(1)
assert len(r.pages)==23
links=set()
for n,p in enumerate(r.pages,1):
    t=p.extract_text()
    assert not re.search(r'[\u3400-\u9fff\ufffd]',t)
    assert not re.search(r'\banonymous\b',t,re.I)
    assert len(t)>1100 and '22 December 2026' in t
    if n==19:
        assert all(x in t for x in ('1.185', '1.156', '1.524', '0.656'))
    if n==21:
        assert all(x in t for x in ('1.147', '1.504', '1.893', '2.184', '117', '120'))
    if n==22:
        assert all(x in t for x in ("Proposition C.1", "11.125", "25.900"))
    if n==23:
        assert all(x in t for x in ("Table 9", "1.521", "1.748", "0.826", "0.845", "0.652", "0.666"))
    for annot in p.get('/Annots',[]):
        uri=annot.get_object().get('/A',{}).get('/URI')
        if uri: links.add(str(uri))
assert links==set(re.findall(r'"(https://[^"]+)"',s))
assert len(links)==26
print("PASS. 23 pages, 26 distinct external links, matching title, no author metadata or placeholder.")
