% Book layout: trim size, type area, the aligned English and Arabic
% columns' headings, running heads, contents, footnotes, lists and the
% front-matter pages built from the metadata.
\NeedsTeXFormat{LaTeX2e}
\ProvidesClass{izziyah}

\newif\ifizz@glosses
\newif\ifizz@review
\DeclareKeys{
  glosses.if = izz@glosses,
  review.if = izz@review,
}
\ProcessKeyOptions

\LoadClass[
  fontsize=11pt,
  twoside,
  open=right,
  cleardoublepage=empty,
  chapterprefix=true,
  numbers=noenddot,
  headings=small,
]{scrbook}

\RequirePackage{izziyah-markup}
\RequirePackage{izziyah-terms}

% ------------------------------------------------------------ Type area

% Bilingual chapters use the full measure; English-only parts use a
% narrower one that keeps the line length readable.
\newcommand*\izz@bilingualmeasure{5.7in}
\newcommand*\izz@monolingualmeasure{4.6in}
\newcommand*\izz@typearea{%
  hcentering, top=0.85in, lines=43, headheight=24pt, headsep=12pt,
  footskip=38pt}

\RequirePackage[paperwidth=\trimwidth, paperheight=\trimheight]{geometry}
\edef\izz@tempa{\noexpand\geometry{%
  textwidth=\izz@bilingualmeasure, \izz@typearea}}
\izz@tempa

\newif\ifizz@wide \izz@widetrue
\newcommand*\izz@usewide{%
  \ifizz@wide\else\restoregeometry\global\izz@widetrue\fi}
\newcommand*\izz@usenarrow{%
  \ifizz@wide
    \edef\izz@tempa{\noexpand\newgeometry{%
      textwidth=\izz@monolingualmeasure, \izz@typearea}}%
    \izz@tempa
    \global\izz@widefalse
  \fi}

% A chapter set by \bilingual takes the full measure; any other chapter
% is English only.
\newcommand*\izz@choosemeasure{%
  \ifizz@bilingual\izz@usewide\else\izz@usenarrow\fi}
\AddToHook{cmd/chapter/before}{\izz@choosemeasure}
\AddToHook{cmd/addchap/before}{\izz@choosemeasure}
\AddToHook{begindocument/end}{\izz@usenarrow}

\frenchspacing
\raggedbottom
\emergencystretch=1.5em
% A line that ends at an unbreakable transliterated word runs loose; only
% report lines looser than that.
\hbadness=2000
\clubpenalty=10000
\widowpenalty=10000

% ------------------------------------------------- Running heads, folios

\RequirePackage[headsepline=false]{scrlayer-scrpage}
\clearpairofpagestyles
\lehead{\izz@englishhead}
\rohead{\normalfont\foreignlanguage{arabic}{\izz@arabichead}}
\ofoot*{\pagemark}
\renewcommand*\chaptermarkformat{\chapapp~\thechapter\enspace}
% Left pages carry the English chapter title, right pages the Arabic one.
% The titles are kept in macros because marks set outside the bilingual
% columns do not reach the pages that paracol builds.
\newcommand*\izz@englishhead{}
\newcommand*\izz@arabichead{}
\renewcommand*\chaptermark[1]{%
  \protected@xdef\izz@englishhead{%
    \Ifnumbered{chapter}{\chaptermarkformat}{}\unexpanded{#1}}%
  \global\let\izz@arabichead\izz@arabictitle
}
\setkomafont{pageheadfoot}{\normalfont\itshape}
\setkomafont{pagenumber}{\normalfont}

% The page is built with whatever language was current when it filled up,
% which is Arabic whenever the break falls in the Arabic column.
\AddToHook{build/page/reset}{\selectlanguage{british}}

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
  prefixfont=\Large,
  beforeskip=30pt,
  innerskip=4pt,
  afterskip=24pt,
  afterindent=false,
]{chapter}
\renewcommand*\chapterformat{\chapapp~\thechapter}
\RedeclareSectionCommand[
  font=\normalfont\itshape\large,
  beforeskip=18pt plus 4pt minus 2pt,
  afterskip=8pt plus 1pt,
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
\newcommand*\izz@listindent{1.9em}
\setlist{
  listparindent=0pt,
  parsep=0.45\baselineskip,
  itemsep=0.3\baselineskip,
  topsep=0.6\baselineskip,
  leftmargin=\izz@listindent,
  labelsep=0.5em,
}
\SetEnumitemKey{nested}{itemsep=0.1\baselineskip, topsep=0.3\baselineskip}
\setlist[enumerate,1]{label=\arabic*.}
\setlist[enumerate,2]{label=\alph*), nested}
\setlist[enumerate,3]{label=\roman*., nested}
\setlist[itemize,2]{nested}
\setlist[itemize,3]{nested}

% ------------------------------------------------------- Paired headings

\RequirePackage{izziyah-parallel}

\renewcommand\chapterlineswithprefixformat[3]{%
  \ifx\izz@arabictitle\@empty
    #2#3%
  \else
    \izz@headpair{b}{#2#3}{\Large}{\izz@arabictitle}%
  \fi
}
\renewcommand\sectionlinesformat[4]{%
  \ifx\izz@arabictitle\@empty
    \@hangfrom{\hskip#2#3}{#4}%
  \else
    \izz@headpair{t}{#3#4}{\normalsize}{\izz@arabictitle}%
  \fi
}

% ---------------------------------------------------- Front-matter pages

% A page that carries only the given content, set at its head.
\newcommand\openingpage[1]{\clearpage#1\clearpage}

% Title page, built from the metadata.
\renewcommand*\maketitle{%
  \begin{titlepage}
    \centering
    \vspace*{130pt}%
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
  \let\term\izz@termstring
  \let\Term\izz@Termstring
  \let\terms\izz@termsstring
  \let\Terms\izz@Termsstring
}
\AddToHook{begindocument/before}{%
  \hypersetup{
    pdftitle={\bookdata{title}},
    pdfauthor={\bookdata{author-translit}},
    pdfsubject={\bookdata{subtitle}},
  }%
}
