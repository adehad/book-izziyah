# Al-Muqaddimah al-Izziyyah (English and Arabic)

LaTeX source for a bilingual edition of *Al Muqaddimah al-Izziyyah lil-Jama'at al-Azhariyyah*, a Maliki fiqh text by Abu al-Hasan ali al-Maliki Ash-shadhili.
The English translation and notes are by Y.A. Quadri and I.O. Oloyede.
Each page sets the English on the left and the Arabic on the right, with every passage starting level with its counterpart.

The English starts from the 2012 typeset edition and corrects it against the Arabic matn.

## Build

You need LuaLaTeX and `latexmk` from TeX Live or MiKTeX.
Run the commands from the repository root, because the Arabic font and the content files are found by relative path.

| Command | Result |
| --- | --- |
| `latexmk` | `build/izziyah.pdf`, the book |
| `latexmk cover.tex` | `build/cover.pdf`, the cover spread |
| `latexmk -C` | removes the build output |

`latexmkrc` selects the engine, the output directory and the search path for the class files.

### Checking the content

`tools/check_units.py` reads the content files of the bilingual chapters without LaTeX and lists every problem in them, as `file:line: message`:

```sh
uv run tools/check_units.py
```

| | Build | `check_units.py` |
| --- | --- | --- |
| Time | about a minute | under a second |
| Reports | the problems of the first chapter that has any, or the first error in the text | every problem in every chapter |
| Needs | LuaLaTeX | uv |

It finds:

- the problems with markers, IDs and `\sync` lines that the build finds when it reads a chapter;
- a `\term` key, or a form of a term, that is not in `terms.tex`;
- a brace or an environment that a unit opens and does not close;
- a list that is not closed before the next title, which the build lets pass.

Errors that only typesetting can find, such as an undefined command, are left to the build.

CI runs it beside the build.

### Class options

| Option | Effect |
| --- | --- |
| `glosses` | prints the text marked `\gloss{...}` in the Arabic, in brackets and smaller type |
| `review` | makes the glossary list the whole terminology table, mark the entries under review and name the source of each rendering |

Set them in `izziyah.tex`, for example `\documentclass[glosses]{izziyah}`.

## Layout

```text
izziyah.tex          book: the order of the parts
cover.tex            cover spread: back cover blurb
metadata.tex         title, author, translators, publisher, ISBN
terms.tex            terminology table
content/
  en/                English side of the bilingual chapters
  ar/                Arabic side of the bilingual chapters
  frontmatter/       English-only front matter
  chapters/          chapters that are still English only
fonts/               Scheherazade New and its licence
latex/
  izziyah.cls           book layout
  izziyah-cover.cls     cover layout
  izziyah-parallel.sty  aligned columns for the two languages
  izziyah-units.lua     reads the content files, pairs the units and reports their problems
  izziyah-terms.sty     terminology macros and the glossary
  izziyah-markup.sty    semantic markup used by the content files
  izziyah-base.sty      fonts, languages, trim size, metadata, title block
tools/               maintenance scripts
```

## Page design

| Property | Value |
| --- | --- |
| Trim size | 7in by 10in |
| Bilingual text block | 5.7in wide, two equal columns, 22pt apart |
| English-only text block | 4.6in wide |
| English | Alegreya, 11pt on 16pt leading in the columns |
| Arabic | Scheherazade New, 14.3pt on 24pt leading |
| Footnotes | one block across the foot of the page |

Three English lines take the depth of two Arabic lines.

The two sides are set level at sync points: the start of every unit, and the points inside a unit described under [Sync points](#sync-points).
The text from one sync point to the next is a stretch.

- Both sides of a stretch put their first baseline at the same height, and each side keeps its own even leading below that.
- A stretch ends where its longer side ends. Inside a unit the longer side runs on into the next stretch at its own leading, and the shorter side waits for it.
- The next unit starts 8pt below the end of a unit, or 4pt when a list runs across the two units.
- A list inside a unit follows the text above it without space, and the text after it starts 8pt below its last item.

Page breaks keep the sides level too.

| Case | What the page does |
| --- | --- |
| a stretch fits in the space left | it stays on the page |
| a stretch is longer than the space left, and both sides can start in it | both columns fill the page and continue on the next, each breaking between its own lines |
| either side cannot start in the space left | the whole stretch starts the next page, so one side never starts a page ahead of the other |
| a section title | it stays with the start of the passage below it |
| the last passage of a chapter | it stays with the tailpiece |
| the head of a page | both columns put their first baseline at the same height, whether a stretch starts there or continues |

A side can start when it has a place to break in the space left.
A paragraph breaks no nearer than two lines to its start or its end, so a paragraph of three lines or fewer does not break, and the footnotes called from the stretch need their room on the page as well.

Inside a stretch the two columns break on their own, so the sides drift apart until the next sync point.
The build warns of a stretch taller than a page, with the file and line where it starts:

```text
content/ar/example.tex:14: warning: unit 'example.pillars.restraint' runs 1.2 pages between sync points; split it or add \sync
```

Keep stretches short, one paragraph or one list item, and the columns stay close.

A chapter set with `\bilingual` uses the full text block.
Any other chapter is English only and uses the narrow one.

Footnotes are the translators' notes.
Notes called from either column are numbered in one sequence and gathered at the foot of the page.

## Writing content

Content files say what a piece of text is and leave its appearance to the class.
They hold no fonts, sizes, spacing or line breaks.

Write one sentence per line, so a diff shows the sentence that changed.

### Bilingual chapters

A bilingual chapter is two files with the same name, `content/en/<name>.tex` and `content/ar/<name>.tex`.
`\bilingual{<name>}` in `izziyah.tex` sets them side by side and closes the chapter with the tailpiece.

Each file is a sequence of units.
A unit starts at a marker that carries its ID and runs to the next marker.
A marker stands at the start of a line of its own.

| Marker | Unit |
| --- | --- |
| `\chapter{id}` | title of a numbered chapter |
| `\closing{id}` | title of the unnumbered chapter that closes the book |
| `\section{id}` | title of a section |
| `\unit{id}` | a passage of text |

The two files are joined by ID.

- The Arabic file sets the order. The order of the units in the English file does not matter, though keeping it the same makes the files easier to compare.
- Every ID must occur once in each file, with the same marker. An ID that is missing on one side, occurs twice, or is a title on one side and a passage on the other stops the build.
- IDs are unique across the whole book. Start each with the chapter's name and describe the passage, such as `fasting.intention.overnight`. Do not number them, so that adding a unit never renames another.
- A passage that exists in one language only still needs its marker in the other file, followed by nothing.
- When one English passage answers two Arabic paragraphs, or the reverse, keep them in one unit and separate the paragraphs with a blank line.

`content/ar/example.tex`:

```latex
\chapter{example}
الباب الرابع في الصوم

\unit{example.pillars}
وللصوم ثلاثة أركان:

\unit{example.pillars.restraint}
الأول: الإمساك عن المفطرات.

\unit{example.pillars.intention}
الثاني: النية، ويشترط فيها أن تكون:

\unit{example.intention.specific}
\begin{enumerate}
\item
  معينة.

\unit{example.intention.overnight}
\item
  مُبيتة، فلا تصح نهارا.
\end{enumerate}

\section{example.recommended}
فصل \editorial{في مستحبات الصوم}

\unit{example.recommended.acts}
يُستحب تقديم الفطر.
```

`content/en/example.tex`:

```latex
\chapter{example}
Fasting

\unit{example.pillars}
\Term{sawm} has three \terms{rukn}:

\unit{example.pillars.restraint}
\begin{enumerate}
\item
  Restraint from \terms{muftir}.

\unit{example.pillars.intention}
\item
  \Term{niyyah}.

\unit{example.intention.specific}
  It is a \term{shart} that the \term{niyyah} must be specific.

\unit{example.intention.overnight}
  The \term{niyyah} should be made before day-break.\footnote{That is, during the night.}
\end{enumerate}

\section{example.recommended}
Other provisions

\unit{example.recommended.acts}
It is \term{mustahabb} to hasten the \term{fitr}.
```

`content/ar/04-fasting.tex` and `content/en/04-fasting.tex` are the full model.

#### Lists across units

A list may run across several units, and the two languages need not agree on what is a list.
In the example the English numbers the three pillars and the Arabic does not, while the Arabic numbers the conditions of the intention and the English does not.

- Put the marker before `\item` to make the item a unit of its own.
- Put the marker inside an item to split the item: the text after the marker continues the item without a new number.
- Keep `\begin{...}` in the same unit as its first `\item`, and `\end{...}` in the same unit as its last.
- A list inside a single unit needs none of this.

#### Sync points

Inside a unit the two sides are set level again at each sync point.

| The unit has | Sync points |
| --- | --- |
| `\sync` lines, the same number on both sides | each `\sync`, paired in order |
| no `\sync`, and the same number of paragraphs on both sides | each paragraph, paired in order |
| no `\sync`, and a different number of paragraphs | none: the unit is one stretch |

A paragraph here is what a blank line, an `\item` or the `\begin` of a list starts, so a list item counts as a paragraph, and a numbered item on one side pairs with a plain paragraph on the other.
A group in braces and an environment other than a list are never divided.

Most units need no markup: write the same number of paragraphs on both sides and they are set level.
Use `\sync` when the paragraphs do not correspond one to one, to say where the sides meet.
Put it on a line of its own between two paragraphs or before an `\item`.

`content/en/example.tex`, where the first two paragraphs answer one Arabic paragraph:

```latex
\unit{example.expiation}
Whoever breaks the fast deliberately owes an expiation.

It is one of three things.
\sync
The first is to feed sixty poor people.
```

`content/ar/example.tex`:

```latex
\unit{example.expiation}
ومن أفطر عامدا فعليه الكفارة، وهي أحد ثلاثة أشياء.
\sync
الأول: إطعام ستين مسكينا.
```

#### Errors

The build reports an error in a content file as `file:line: message`, the form editors jump to, and names the unit:

```text
./content/en/04-fasting.tex:13: Undefined control sequence
l.13 ... \term*{madhy} or (deliberate) vomit. \oops
content/en/04-fasting.tex:11: in unit 'fasting.pillars.restraint'
```

| Error | Reported at |
| --- | --- |
| a missing, repeated or mismatched ID, a marker that does not start a line of its own, or text before the first marker | the marker, for every such problem in the chapter at once, before any of the chapter is set |
| a different number of `\sync` lines on the two sides of a unit | the first `\sync` of the unit, in the same list |
| an error in the text of a passage | the line of the text |
| an argument whose closing brace is missing | the last line of the stretch |
| a group, or an environment other than a list, left open | the first line of the stretch |
| `\sync` inside a line, a group or an environment other than a list | the line of the `\sync` |
| an error in a title | the `\bilingual` line of `izziyah.tex`, followed by the line of the title |

TeX reads an argument to its end before it sets it, so an error inside an argument that runs over several lines, such as a long footnote, is reported at the line where the argument ends.

#### Arabic text

Write the Arabic as plain Unicode in reading order.
Digits typed with the Latin digits print as Arabic-Indic numerals, and `enumerate` numbers its items the same way, so do not type item numbers.

| Markup | Meaning |
| --- | --- |
| `\editorial{...}` | words supplied by the editor of the Arabic edition, such as the title of an untitled section; printed in square brackets |
| `\gloss{...}` | a gloss by al-Sharnubi within the text; printed only under the `glosses` option |

### Inline markup

| Markup | Meaning |
| --- | --- |
| `\term{key}` and its variants | technical term, printed from the terminology table |
| `\translit{ṭarīqah}` | transliterated Arabic that is not in the table: a phrase or a name |
| `\work{Ar-Risālah}` | title of a book or other work |
| `\quran{25:48}`, `\quran{87}` | Qur'an citation by surah and ayah, or by surah |
| `\enquote{...}` | quotation |
| `\emph{...}` | emphasis |
| `\clarify{...}` | words the translator adds for clarity that the Arabic does not say; printed in square brackets |
| `\footnote{...}` | note explaining what the matn says; never an opinion or a ruling the matn does not give |
| `\query{...}` | question to settle with a teacher; prints a red numbered mark linked to the question on the "Questions for review" page |

### Block markup

| Markup | Meaning |
| --- | --- |
| `enumerate`, `itemize` | numbered and bulleted lists, up to three levels |
| `\leadin{...}` | sentence that introduces the list after it |
| `itemnote` | note inside a list item, set one level further in; the optional argument is its heading |
| `\basmala` | the basmala in Arabic script |
| `\invocation{...}` | opening invocation above the first paragraph |
| `\signed{A, B}` | signatories at the end of a part |
| `\tailpiece` | ornament that closes an English-only chapter |
| `aboutpublisher`, `disclaimer` | the publisher's front-matter notices |

English-only parts use `\chapter{Title}` and `\section{Title}` with the title as the argument, and are read with `\input`.

### Metadata and generated pages

| Markup | Meaning |
| --- | --- |
| `\bookmetadata{key = value, ...}` | sets the book's metadata, in `metadata.tex` |
| `\bookdata{key}` | prints one metadata value |
| `\maketitle`, `\makeimprint` | title page and copyright page, built from the metadata |
| `\openingpage{...}` | page that carries only the given content |
| `\printglossary` | the glossary |
| `\printqueries` | the "Questions for review" page, set only while a `\query` is open |
| `cover` | cover spread; its body is the back cover blurb |

## Terminology

`terms.tex` defines every technical term once.
The English text names a term by its key and the class prints the rendering from the table, so a term cannot be translated two ways.
A key that is not in the table stops the build.

```latex
\defterm{qada}{
  ar = قضاء,
  translit = qaḍāʾ,
  en = making up,
  verb = make up,
  gloss = {Doing an act of worship after its set time has passed.},
  source = standard,
}
```

| Field | Meaning |
| --- | --- |
| `ar` | the term in Arabic |
| `translit` | its transliteration |
| `en` | the English rendering; a term without it stays untranslated and prints as its transliteration in italics |
| `plural` | plural of the rendering, when adding an s is wrong |
| `gloss` | the explanation printed in the glossary |
| `source` | `standard` when the rendering follows the terminology standard, `own` when the standard does not cover the term |
| `status` | `review` marks a rendering that awaits a decision |
| `sort` | glossary sort key, when the rendering contains markup |
| any other name | a further form of the rendering, such as `adj`, `noun`, `verb` or `adv`; `<form>-plural` gives its plural |

`ar`, `translit`, `gloss` and `source` are required.

| Markup | Prints |
| --- | --- |
| `\term{qada}` | making up |
| `\Term{qada}` | Making up |
| `\terms{rukn}`, `\Terms{rukn}` | pillars, Pillars |
| `\term[verb]{qada}` | make up |
| `\terms[noun]{wajib}` | obligatory acts |
| `\term*{madhy}` | pre-seminal fluid (*madhy*) |
| `\termtranslit{qada}` | *qaḍāʾ* |

When the sentence needs a form the table lacks, add the form to the entry instead of typing the word.

The renderings and the transliteration style follow the owner's terminology standard, a bilingual edition of *Tadrīb al-Sālik*.
Two renderings are fixed by this book: `najasah` is impurity, a substance, and `hadath` stays transliterated, a state of the person, with the prose saying "state of" where the state is meant.

The glossary lists the terms the text has used, in the alphabetical order of their English renderings, each with its transliteration, its Arabic and its gloss.
Untranslated terms sort by their transliteration.

## Relation to the printed edition

The printed edition has typos, repeated paragraphs, missing passages and rulings that the English gets wrong.
The source corrects these against a vocalised edition of the Arabic matn, and prints technical terms from the terminology table, so the wording no longer matches the printed edition.
The history keeps the printed text as its own commit, so `git diff` against it shows every correction.

The PDF of the printed edition is not in the repository.
If you have it, `tools/compare_text.py` lists every wording difference between it and the English of the built book:

```sh
uv run tools/compare_text.py path/to/edition.pdf
```

Punctuation is normalised in three ways: straight quotes become `\enquote`, a spaced hyphen that acts as a dash becomes an en dash, and spaced full stops become `\ldots`.

## Fonts

| Use | Font | Source |
| --- | --- | --- |
| English | Alegreya | TeX Live and MiKTeX |
| Arabic | Scheherazade New | `fonts/ScheherazadeNew`, under the SIL Open Font License in that directory |
| Ornament | Fourier ornaments | TeX Live and MiKTeX |
