"""PDF checks for the AI4Math preprint layout. Always inspect a visual rendering as well."""
import argparse, re
from pathlib import Path
from pypdf import PdfReader
import pdfplumber

def inspect(path):
    errors = []
    pdf = PdfReader(path)
    meta = pdf.metadata or {}
    if str(meta.get("/Author", "")).strip():
        errors.append("PDF Author field is populated")
    if not str(meta.get("/Title", "")).strip():
        errors.append("Missing PDF title")
    xmp = pdf.xmp_metadata
    if xmp and any(str(a).strip() for a in (xmp.dc_creator or [])):
        errors.append("XMP creator field is populated")
    if not pdf.pages:
        errors.append("No pages")
    src = Path(__file__).with_name("paper.tex").read_text(encoding="utf-8")
    title = re.search(r"pdftitle=\{([^}]+)\}", src).group(1)
    if meta.get("/Title") != title:
        errors.append("PDF title differs from source")
    expected = set(re.findall(r"\\href\{([^}]+)\}", src))
    actual, internal = set(), set()
    dests = pdf.named_destinations
    anchors = {f"section.{n}" for n in range(1, 17)}
    anchors.update(f"theorem.{n}" for n in range(1, 7))
    anchors.update(f"table.{n}" for n in range(1, 10))
    anchors.update(["appclaim.B.1", "appclaim.C.1", "appendix.A", "appendix.B", "appendix.C"])
    anchors.update("cite." + key for key in re.findall(r"\\bibitem\[.*?\]\{([^}]+)\}", src))
    if missing := anchors.difference(dests):
        errors.append(f"Missing PDF destinations: {sorted(missing)}")
    for letter, page in zip("ABC", (19, 20, 22)):
        d = dests.get(f"appendix.{letter}")
        if d and pdf.get_destination_page_number(d) + 1 != page:
            errors.append(f"Update the documentation link to Appendix {letter}")
    if len(pdf.pages) != 26:
        errors.append("Unexpected page count for this edition")
    seen = set()
    for i,page in enumerate(pdf.pages,1):
        if abs(float(page.mediabox.width)-612)>0.6 or abs(float(page.mediabox.height)-792)>0.6:
            errors.append(f"Page {i} is not US Letter")
        for ref in page.get("/Annots", []):
            link = ref.get_object()
            action = link.get("/A", {})
            if uri := action.get("/URI"):
                actual.add(str(uri))
            if key := action.get("/D") or link.get("/Dest"):
                internal.add(str(key))
        fonts=page["/Resources"].get_object().get("/Font")
        for font in (fonts.get_object().values() if fonts else []):
            item=font.get_object()
            for ref in item.get("/DescendantFonts", [font]):
                f=ref.get_object()
                name=str(f.get("/BaseFont", "unknown"))
                if name in seen:
                    continue
                seen.add(name)
                desc=f.get("/FontDescriptor")
                if not desc or not any(k in desc.get_object() for k in ("/FontFile", "/FontFile2", "/FontFile3")):
                    errors.append(f"Check font embedding on page {i}: {name}")
    if len(expected) != 26 or actual != expected:
        errors.append(f"External link mismatch: {actual ^ expected}")
    if not internal or internal.difference(dests):
        errors.append(f"Check internal links: {internal.difference(dests)}")
    markers = {19: ("1.185", "1.156", "1.524", "0.656"),
               21: ("1.147", "1.504", "1.893"), 22: ("2.184", "117", "120", "Proposition C.1"),
               23: ("11.125", "25.900"), 24: ("Table 9", "1.521", "1.748", "0.826", "0.845", "0.652", "0.666")}
    with pdfplumber.open(path) as book:
        for i,page in enumerate(book.pages,1):
            chars=[c for c in page.chars if c["text"].strip()]
            text=page.extract_text() or ""
            compact = "".join(text.split())
            for marker in markers.get(i, ()):
                if marker.replace(" ", "") not in compact:
                    errors.append(f"Missing {marker} on page {i}")
            if "??" in text or re.search(r"[\u3400-\u9fff]|\banonymous\b", text, re.I):
                errors.append(f"Unexpected text or unresolved reference on page {i}")
            if i==1 and re.search(r"(?im)^\s*(anonymous(?: authors?)?|author name|tbd)\s*$",text):
                errors.append("Possible author placeholder on first page")
            if "TODO" in text or "\ufffd" in text:
                errors.append(f"Placeholder or replacement character on page {i}")
            if not any(66<c["top"]<708 for c in chars):
                errors.append(f"Check for an empty page at {i}")
            out=[c for c in chars if c["x0"]<87 or c["x1"]>525 or c["top"]<24 or c["bottom"]>770]
            if out:
                errors.append(f"Page {i}: {len(out)} glyph(s) outside the layout, first near y={out[0]['top']:.1f}")
            if "".join(c["text"] for c in chars if c["top"]>710 and 270<c["x0"]<342)!=str(i):
                errors.append(f"Check centered folio on page {i}")
            page.close()
    return len(pdf.pages),len(seen),errors

if __name__=="__main__":
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("pdf", nargs="?", type=Path, default=Path(__file__).parent / "output" / "pdf" / "ridge-gains.pdf")
    count,fonts,issues=inspect(ap.parse_args().pdf)
    for error in issues:
        print("CHECK",error)
    print(f"{count} pages, {fonts} direct resource fonts, {len(issues)} flags. Inspect the rendered pages as well.")
    raise SystemExit(int(bool(issues)))
