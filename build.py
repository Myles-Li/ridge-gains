"""Compile an English preprint with the pinned official JMLR style and Tectonic."""
import argparse
import hashlib
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
import urllib.request

STYLE_SHA = "a430a875d561235951800e4e21d2631e18ddf0b369646ec276f43ea5080f27c3"
STYLE_REV = "f413f638b407af76074813f8f88a82a7a5a81e9d"
STYLE_URL = f"https://raw.githubusercontent.com/JmlrOrg/jmlr-style-file/{STYLE_REV}/jmlr2e.sty"

def verify_style(folder):
    path = folder / "jmlr2e.sty"
    if not path.is_file():
        raise SystemExit(f"Missing official style. Obtain {STYLE_URL} and save it beside the .tex file.")
    if hashlib.sha256(path.read_bytes()).hexdigest() != STYLE_SHA:
        raise SystemExit("Official style differs from the pinned file. Check the version and LF line endings.")

def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("source", type=Path, nargs="?", default=Path(__file__).with_name("paper.tex"))
    p.add_argument("--output", type=Path)
    p.add_argument("--cached", action="store_true", help="Allow only already cached TeX resources")
    p.add_argument("--style", type=Path, help="Local unmodified jmlr2e.sty for an offline build")
    a = p.parse_args()
    src = a.source.resolve(strict=True)
    out = (a.output or src.parent / "output" / "pdf" / "ridge-gains.pdf").absolute()
    if src.suffix != ".tex" or out.suffix.lower() != ".pdf" or out.is_symlink():
        p.error("Use a .tex input and a regular .pdf output.")
    style = a.style or src.with_name("jmlr2e.sty")
    if (a.style or a.cached) and not style.is_file():
        p.error(f"Supply --style pointing to {STYLE_URL} downloaded in advance.")
    body = src.read_text(encoding="utf-8")
    if "TODO" in body:
        p.error("Complete the draft before building.")
    code = re.sub(r"(?<!\\)%[^\n]*", "", body)
    if r"\usepackage[preprint]{jmlr2e}" not in code or r"\author{}" not in code:
        p.error("Keep the official preprint option and the empty author declaration.")
    if re.search(r"\\(?:jmlrheading|editor)\b|\\author\s*\{\s*[^}\s]",code):
        p.error("Check the title block for journal or author fields.")
    tex = shutil.which("tectonic")
    if not tex:
        p.error("Install Tectonic and put it on PATH.")
    out.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix=".jmlr-",dir=out.parent) as temp, \
            tempfile.TemporaryDirectory(prefix="jmlr-font-") as font_tmp:
        work = Path(temp)
        shutil.copyfile(src, work / src.name)
        if style.is_file():
            shutil.copyfile(style, work / "jmlr2e.sty")
        else:
            print("Fetching the official JMLR style from", STYLE_URL)
            with urllib.request.urlopen(STYLE_URL, timeout=45) as response:
                (work / "jmlr2e.sty").write_bytes(response.read())
        verify_style(work)
        cmd = [tex, "--untrusted", "--outdir", temp, "--keep-logs"]
        if a.cached:
            cmd.append("--only-cached")
        env = os.environ.copy()
        env.setdefault("SOURCE_DATE_EPOCH", "1797984000")  # 2026-12-23 UTC
        if os.name == "nt" and "FONTCONFIG_FILE" not in env:
            # A process-local Windows font configuration. The cache expires with this build.
            import xml.sax.saxutils as xml
            fonts = Path(os.environ["WINDIR"])/"Fonts"
            conf = Path(font_tmp)/"fonts.conf"
            conf.write_text("<fontconfig><dir>"+xml.escape(fonts.as_posix())+"</dir><cachedir>"
                            +xml.escape(Path(font_tmp).as_posix())+"</cachedir></fontconfig>",encoding="utf-8")
            env["FONTCONFIG_FILE"] = str(conf)
        z = subprocess.run(cmd+[src.name], cwd=work, env=env, stdout=subprocess.PIPE,
                           stderr=subprocess.STDOUT,encoding="utf-8",errors="replace")
        print(z.stdout)
        fatal = r"Overfull \\[hv]box|undefined (?:references|citations)|(?:Citation|Reference).*undefined|multiply defined|Missing character:|Font shape .*undefined"
        log = work / (src.stem + ".log")
        diagnostics = log.read_text(encoding="utf-8", errors="replace") if log.exists() else ""
        if z.returncode or re.search(fatal, z.stdout + diagnostics, re.I):
            for line in diagnostics.splitlines():
                if re.search(fatal, line, re.I):
                    print(line)
            raise SystemExit("Resolve the build diagnostics. No PDF was replaced.")
        pdf = Path(temp)/(src.stem+".pdf")
        if not pdf.is_file() or not pdf.read_bytes().startswith(b"%PDF-"):
            raise SystemExit("No valid output.")
        os.replace(pdf,out)
    print("Official JMLR style", STYLE_REV)
    print(out,hashlib.sha256(out.read_bytes()).hexdigest())

if __name__ == "__main__":
    main()
