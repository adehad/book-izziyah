# Al-Muqaddimah al-Izziyyah (English)

LaTeX source for the English translation of *Al Muqaddimah al-Izziyyah lil-Jama'at al-Azhariyyah*, a Maliki fiqh text by Abu al-Hasan ali al-Maliki Ash-shadhili, translated and annotated by Y.A. Quadri and I.O. Oloyede.

The text follows the 2012 typeset edition word for word.

## Build

You need LuaLaTeX and `latexmk` from TeX Live or MiKTeX.

| Command | Result |
| --- | --- |
| `latexmk` | `build/izziyah.pdf`, the book |
| `latexmk cover.tex` | `build/cover.pdf`, the cover spread |
| `latexmk -C` | removes the build output |

`latexmkrc` selects the engine, the output directory and the search path for the class files.

## Layout

```text
izziyah.tex          book: the order of the parts
cover.tex            cover spread: back cover blurb
metadata.tex         title, author, translators, publisher, ISBN
content/
  frontmatter/       publisher note, disclaimer, preface, introduction
  chapters/          one file per chapter
latex/
  izziyah.cls        book layout
  izziyah-cover.cls  cover layout
  izziyah-markup.sty semantic markup used by the content files
  izziyah-base.sty   fonts, languages, metadata, title block
tools/               maintenance scripts
```

## Writing content

Content files say what a piece of text is and leave its appearance to the class.
They hold no fonts, sizes, spacing or line breaks.

Write one sentence per line, so a diff shows the sentence that changed.

### Inline markup

| Markup | Meaning |
| --- | --- |
| `\translit{ṭarīqah}` | transliterated Arabic: a term, phrase or name |
| `\work{Ar-Risālah}` | title of a book or other work |
| `\quran{25:48}`, `\quran{87}` | Qur'an citation by surah and ayah, or by surah |
| `\enquote{...}` | quotation |
| `\emph{...}` | emphasis |
| `\footnote{...}` | translators' note |
| `\arabicphrase{...}` | text in Arabic script |

### Block markup

| Markup | Meaning |
| --- | --- |
| `\chapter{...}`, `\section{...}` | chapter and section headings |
| `enumerate` | numbered list, up to three levels: `1.`, `a)`, `i.` |
| `\leadin{...}` | sentence that introduces the list after it |
| `\basmala` | the basmala in Arabic script |
| `\invocation{...}` | opening invocation above the first paragraph |
| `\signed{A, B}` | signatories at the end of a part |
| `\tailpiece` | ornament that closes a chapter |
| `aboutpublisher`, `disclaimer` | the publisher's front-matter notices |

### Metadata and generated pages

| Markup | Meaning |
| --- | --- |
| `\bookmetadata{key = value, ...}` | sets the book's metadata, in `metadata.tex` |
| `\bookdata{key}` | prints one metadata value |
| `\maketitle`, `\makeimprint` | title page and copyright page, built from the metadata |
| `\openingpage{...}` | page that carries only the given content |
| `cover` | cover spread; its body is the back cover blurb |

## Fidelity to the printed edition

The printed edition contains typos, repeated paragraphs and a few places where text is missing.
The source keeps them as printed.
The PDF of that edition is not in the repository.
If you have it, `tools/compare_text.py` compares the wording of the built book with it and lists every difference:

```sh
uv run tools/compare_text.py path/to/edition.pdf
```

Punctuation is normalised in three ways: straight quotes become `\enquote`, a spaced hyphen that acts as a dash becomes an en dash, and spaced full stops become `\ldots`.

## Fonts

| Use | Font |
| --- | --- |
| Text | TeX Gyre Termes |
| Arabic script | Amiri |
| Ornament | Fourier ornaments |

All three ship with TeX Live and MiKTeX.
