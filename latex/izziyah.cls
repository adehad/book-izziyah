% Book layout: trim size, type area, headings, running heads, contents,
% footnotes, lists and the front-matter pages built from the metadata.
\NeedsTeXFormat{LaTeX2e}
\ProvidesClass{izziyah}

\LoadClass[
  fontsize=12pt,
  twoside,
  open=right,
  cleardoublepage=empty,
  chapterprefix=true,
  numbers=noenddot,
  headings=small,
]{scrbook}

\RequirePackage{izziyah-markup}

% ------------------------------------------------------------ Type area

\RequirePackage[
  paperwidth=6in,
  paperheight=9in,
  textwidth=4.5in,
  hcentering,
  top=63pt,
  lines=34,
  headsep=17.5pt,
  footskip=52.5pt,
]{geometry}

\frenchspacing
\raggedbottom
\emergencystretch=1.5em
% A line that ends at an unbreakable transliterated word runs loose; only
% report lines looser than that.
\hbadness=2000
\clubpenalty=10000
\widowpenalty=10000

% ------------------------------------------------- Running heads, folios

\RequirePackage[automark, headsepline=false]{scrlayer-scrpage}
\clearpairofpagestyles
\lehead{\headmark}
\ofoot*{\pagemark}
\automark{chapter}
\renewcommand*\chaptermarkformat{\chapapp~\thechapter\enspace}
\setkomafont{pageheadfoot}{\normalfont\itshape}
\setkomafont{pagenumber}{\normalfont}

% Front matter carries neither running heads nor folios.
\AddToHook{cmd/frontmatter/after}{%
  \pagestyle{empty}%
  \renewcommand*\chapterpagestyle{empty}%
  \addtocontents{toc}{\protect\setcounter{tocdepth}{-1}}%
}
\AddToHook{cmd/mainmatter/after}{%
  \pagestyle{scrheadings}%
  \renewcommand*\chapterpagestyle{plain.scrheadings}%
  \addtocontents{toc}{\protect\setcounter{tocdepth}{0}}%
}

% ------------------------------------------------------------- Headings

\setcounter{secnumdepth}{0}
\setkomafont{disposition}{\normalfont\bfseries}
\RedeclareSectionCommand[
  font=\LARGE,
  prefixfont=\LARGE,
  beforeskip=44pt,
  innerskip=4pt,
  afterskip=28pt,
  afterindent=false,
]{chapter}
\renewcommand*\chapterformat{\chapapp~\thechapter}
\RedeclareSectionCommand[
  font=\normalfont\itshape\large,
  beforeskip=20pt plus 4pt minus 2pt,
  afterskip=10pt plus 1pt,
  afterindent=false,
]{section}
\renewcommand*\raggedsection{\raggedright}

% ------------------------------------------------------------- Contents

\setcounter{tocdepth}{0}
\DeclareTOCStyleEntry[
  beforeskip=0.9\baselineskip,
  entryformat=\normalfont,
  pagenumberformat=\normalfont,
  linefill=\TOCLineLeaderFill,
  numwidth=1.6em,
]{tocline}{chapter}

% ------------------------------------------------------------ Footnotes

\RequirePackage[bottom]{footmisc}
\deffootnote[1.4em]{1.4em}{1em}{\textsuperscript{\thefootnotemark}}
\setlength\footnotesep{0.9\baselineskip}
\interfootnotelinepenalty=1000

% ---------------------------------------------------------------- Lists

\RequirePackage{enumitem}
\setlist{
  listparindent=0pt,
  parsep=0.45\baselineskip,
  itemsep=0.3\baselineskip,
  topsep=0.6\baselineskip,
}
\SetEnumitemKey{nested}{itemsep=-0.1\baselineskip, topsep=0.3\baselineskip}
\setlist[enumerate,1]{label=\arabic*., leftmargin=2.4em, labelsep=0.5em}
\setlist[enumerate,2]{label=\alph*), leftmargin=2.2em, labelsep=0.5em, nested}
\setlist[enumerate,3]{label=\roman*., leftmargin=1.9em, labelsep=0.5em, nested}

% ---------------------------------------------------- Front-matter pages

% A page that carries only the given content, set at its head.
\newcommand\openingpage[1]{\clearpage#1\clearpage}

% Title page, built from the metadata.
\renewcommand*\maketitle{%
  \begin{titlepage}
    \centering
    \vspace*{110pt}%
    \titleblock\par
    \vspace{28pt}%
    \parbox{\titleblockwidth}{%
      \hrule height 0.8pt
      \vspace{6pt}%
      \small
      \parbox[t]{0.4\linewidth}{\raggedright
        \MakeUppercase{\bookdata{original-publisher}}~\textcopyright}%
      \hfill\textbullet\hfill
      \parbox[t]{0.4\linewidth}{\raggedleft
        \MakeUppercase{\bookdata{publisher-imprint}}~\textcopyright}%
    }\par
  \end{titlepage}
}

% Copyright page, built from the metadata.
\newcommand*\izz@imprintrow[2]{#1: & #2\tabularnewline}
\newcommand*\makeimprint{%
  \begingroup
  \thispagestyle{empty}%
  \null\vfill
  \noindent
  \begin{tabular}{@{}l@{\quad}l@{}}
    \izz@imprintrow{Author}{\translit{\bookdata{author-translit}}}
    \izz@imprintrow{Translation/ Notes}{\bookdata{translators}}
    \izz@imprintrow{Editor}{\bookdata{editor}}
    \izz@imprintrow{Cover Design}{\bookdata{cover-design}}
    \izz@imprintrow{Interior Design}{\bookdata{interior-design}}
    \izz@imprintrow{ISBN}{\bookdata{isbn}}
  \end{tabular}\par
  \medskip
  \noindent Copyright \textcopyright\,\bookdata{copyright-year}
  \bookdata{publisher}\par
  \noindent Published by: \bookdata{publisher}\par
  \noindent \bookdata{url}\par
  \vspace*{\baselineskip}%
  \clearpage
  \endgroup
}

% A page that holds only its content, set at the foot.
\newenvironment{izz@noticepage}{%
  \clearpage\thispagestyle{empty}%
  \null\vfill
}{%
  \par\clearpage
}

% The publisher's description of itself; the argument is its heading.
\newenvironment{aboutpublisher}[1]{%
  \begin{izz@noticepage}%
  \noindent{\large #1}\par\nobreak\noindent\ignorespaces
}{%
  \end{izz@noticepage}%
}

% The publisher's disclaimer.
\newenvironment{disclaimer}{%
  \begin{izz@noticepage}\small
  \noindent\textbf{Disclaimer:}\enspace\ignorespaces
}{%
  \end{izz@noticepage}%
}

% ---------------------------------------------------------- PDF metadata

\RequirePackage[hidelinks, unicode]{hyperref}
\pdfstringdefDisableCommands{%
  \def\translit#1{#1}%
  \def\work#1{#1}%
}
\AddToHook{begindocument/before}{%
  \hypersetup{
    pdftitle={\bookdata{title}},
    pdfauthor={\bookdata{author-translit}},
    pdfsubject={\bookdata{subtitle}},
  }%
}
