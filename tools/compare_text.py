# /// script
# requires-python = ">=3.11"
# dependencies = ["pymupdf"]
# ///
"""Compare the wording of the built book with the reference PDF.

Usage: uv run tools/compare_text.py REFERENCE_PDF [BUILT_PDF]

Prints every place where the sequence of letters in the body text or in the
footnotes differs, and exits non-zero if there is any. Hyphenation, spacing,
punctuation, digits, running heads and folios are ignored, so only wording
changes show up.
"""

import re
import sys
from pathlib import Path

import pymupdf

ROOT = Path(__file__).resolve().parent.parent
DEFAULT_BUILT = ROOT / "build" / "izziyah.pdf"

# The reference PDF was re-saved by a tool that renumbered the glyphs of the
# Times New Roman subsets and dropped their Unicode maps. Each string lists the
# characters for codes 33, 34, 35, ... of that subset, recovered by matching
# glyph outlines against the full fonts.
REFERENCE_GLYPHS = {
    "TimesNewRomanPSMT": "Author:.…Tansli/NeYQdIOyED-RPbgSCv97814263p©0wcmfkjWzq,x“”;BM\"5FḥāLī'ṢJHUZG()‚Vʿ?Ā=K",
    "TimesNewRomanPS-ItalicMT": "Abūal-ḤsnʿīMāikhdZtf'IzyoreEgucmwRKḥʾUSqjṭQCp1PJTB:WvFYOVDHĪNṢṣ2ẒġĀ\".L()ḍḌ3Gx,45678/90",
    "TimesNewRomanPS-BoldMT": "Disclamer:PfChpt1uon2Ry3Az-4Fg5S67Mdv8T9I0Ob,Eq",
    "TimesNewRomanPS-BoldItalicMT": "Zakhʿitāf",
}
FIRST_CODE = 33

# Fonts whose glyphs are not Latin text: Arabic script and ornaments.
NON_TEXT_FONTS = ("xnsh", "fourier", "amiri", "scheherazade")

# Vertical band of the page, as fractions of its height, that holds body text
# and footnotes.
BODY_TOP, BODY_BOTTOM = 0.077, 0.92
FOOTNOTE_MAX_SIZE = 10.5

CMAP_HEAD = (
    "/CIDInit /ProcSet findresource begin\n12 dict begin\nbegincmap\n"
    "/CIDSystemInfo << /Registry (Adobe) /Ordering (UCS) /Supplement 0 >> def\n"
    "/CMapName /Adobe-Identity-UCS def\n/CMapType 2 def\n"
    "1 begincodespacerange\n<00><FF>\nendcodespacerange\n"
)
CMAP_TAIL = "endcmap\nCMapName currentdict /CMap defineresource pop\nend\nend\n"


def open_reference(path: Path) -> pymupdf.Document:
    """Open the reference PDF with working Unicode maps."""
    doc = pymupdf.open(path)
    for xref in range(1, doc.xref_length()):
        obj = doc.xref_object(xref)
        name = re.search(r"/BaseFont /\w+\+([\w-]+)", obj)
        target = re.search(r"/ToUnicode (\d+) 0 R", obj)
        if not (name and target and name.group(1) in REFERENCE_GLYPHS):
            continue
        chars = REFERENCE_GLYPHS[name.group(1)]
        rows = "\n".join(f"<{FIRST_CODE + i:02X}> <{ord(c):04X}>" for i, c in enumerate(chars))
        cmap = f"{CMAP_HEAD}{len(chars)} beginbfchar\n{rows}\nendbfchar\n{CMAP_TAIL}"
        doc.update_stream(int(target.group(1)), cmap.encode())
    return doc


def first_page_with(doc: pymupdf.Document, heading: str) -> int:
    for number, page in enumerate(doc):
        if heading in page.get_text():
            return number
    raise SystemExit(f"{doc.name}: no page contains {heading!r}")


def letters(doc: pymupdf.Document, first_page: int) -> dict[str, str]:
    """Return the letters of the body text and of the footnotes, in reading order."""
    streams = {"body": [], "footnotes": []}
    for page in list(doc)[first_page:]:
        lines = []
        top, bottom = BODY_TOP * page.rect.height, BODY_BOTTOM * page.rect.height
        for block in page.get_text("dict")["blocks"]:
            for line in block.get("lines", []):
                spans = [s for s in line["spans"] if not any(f in s["font"].lower() for f in NON_TEXT_FONTS)]
                if not spans:
                    continue
                size = max(s["size"] for s in spans)
                baseline = max(s["origin"][1] for s in spans if s["size"] == size)
                if top <= baseline < bottom:
                    x = min(s["bbox"][0] for s in spans)
                    lines.append((round(baseline), x, size, "".join(s["text"] for s in spans)))
        for _, _, size, text in sorted(lines):
            kind = "footnotes" if size <= FOOTNOTE_MAX_SIZE else "body"
            streams[kind].append("".join(c for c in text if c.isalpha() or c in "ʿʾ"))
    return {kind: "".join(parts) for kind, parts in streams.items()}


def differences(reference: str, built: str, window: int = 400, anchor: int = 24):
    """Yield (position, removed, added) for each place the two strings diverge.

    Walks both strings in step and, at a mismatch, resynchronises on the nearest
    following run of `anchor` equal characters, which keeps the comparison linear.
    """
    i = j = 0
    while i < len(reference) and j < len(built):
        if reference[i] == built[j]:
            i += 1
            j += 1
            continue
        best = None
        for skip in range(1, window):
            for di in range(skip + 1):
                dj = skip - di
                if reference[i + di:i + di + anchor] == built[j + dj:j + dj + anchor]:
                    best = (di, dj)
                    break
            if best:
                break
        di, dj = best or (len(reference) - i, len(built) - j)
        yield i, reference[i:i + di], built[j:j + dj]
        i += di
        j += dj
    if i < len(reference) or j < len(built):
        yield i, reference[i:], built[j:]


def report(kind: str, reference: str, built: str) -> int:
    count = 0
    for position, removed, added in differences(reference, built):
        count += 1
        before = reference[max(0, position - 30):position]
        after = reference[position + len(removed):position + len(removed) + 30]
        print(f"{kind}: ...{before}[{removed} -> {added}]{after}...")
    return count


def main() -> int:
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    built_path = Path(sys.argv[2]) if len(sys.argv) > 2 else DEFAULT_BUILT
    reference = open_reference(Path(sys.argv[1]))
    built = pymupdf.open(built_path)
    start = "Introduction"
    reference_letters = letters(reference, first_page_with(reference, start))
    built_letters = letters(built, first_page_with(built, start))
    total = sum(report(kind, reference_letters[kind], built_letters[kind]) for kind in reference_letters)
    print(f"{total} difference(s)")
    return 1 if total else 0


if __name__ == "__main__":
    sys.exit(main())
