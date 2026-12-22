"""Compile the standalone Typst source and add running heads and folios."""
from pathlib import Path
import io, os, sys
os.environ["RAYON_NUM_THREADS"] = "1"
import typst
from reportlab.pdfgen.canvas import Canvas
from pypdf import PdfReader, PdfWriter

HERE = Path(__file__).resolve().parent
SOURCE = HERE / "ridge-gains.typ"
OUTPUT = HERE / "output" / "pdf" / "ridge-gains.pdf"

def build():
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    try:
        data, warnings = typst.compile_with_warnings(
            str(SOURCE), root=str(HERE), sys_inputs={"folio":"external"},
            pdf_tags=False, ignore_system_fonts=True)
    except typst.TypstError as err:
        print(getattr(err, "diagnostic", str(err)))
        sys.exit(1)
    if warnings:
        for item in warnings[:8]:
            print(getattr(item, "diagnostic", str(item)))
        sys.exit(1)
    pdf = PdfReader(io.BytesIO(data))
    title = pdf.metadata.title
    writer = PdfWriter(clone_from=pdf)
    for i, page in enumerate(writer.pages, 1):
        w,h = float(page.mediabox.width), float(page.mediabox.height)
        left = 26*72/25.4
        right = w-left
        buf = io.BytesIO()
        head = Canvas(buf, pagesize=(w,h), invariant=1)
        head.setAuthor("")
        head.setFillColorRGB(.24,.32,.37)
        head.setStrokeColorRGB(.70,.77,.79)
        head.setLineWidth(.45)
        if i>1:
            head.setFont("Times-Italic",10)
            head.drawString(left,h-40,"Ridge gains from partial ReLU activations")
            head.setFont("Helvetica",8)
            head.drawRightString(right,h-40,"RESEARCH MANUSCRIPT")
            head.line(left,h-48,right,h-48)
        head.line(left,48,right,48)
        head.setFont("Helvetica",8.5)
        head.drawString(left,32,"Research draft   /   GPU study   /   22 December 2026")
        head.drawRightString(right,32,f"{i}   /   {len(writer.pages)}")
        head.showPage()
        head.save()
        stamp = PdfReader(io.BytesIO(buf.getvalue()))
        page.merge_page(stamp.pages[0])
    writer.metadata=None
    writer.add_metadata({"/Title":title,"/Subject":"Ridge regression, feature screening, and computational complexity"})
    writer.write(str(OUTPUT))
    check = PdfReader(str(OUTPUT))
    assert not check.metadata.author and not getattr(check.xmp_metadata, "dc_creator", None)
    print(f"Built {OUTPUT.name} ({len(check.pages)} pages, {OUTPUT.stat().st_size} bytes)")
if __name__=="__main__":
    build()
