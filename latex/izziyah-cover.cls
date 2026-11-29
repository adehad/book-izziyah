% Cover spread: back cover, spine and front cover on one sheet.
\NeedsTeXFormat{LaTeX2e}
\ProvidesClass{izziyah-cover}

\LoadClass{article}
\RequirePackage{izziyah-base}
\RequirePackage{tikz}
\usetikzlibrary{calc}

% Two panels of the trim size joined by the spine.
\newlength\coverpanelwidth
\setlength\coverpanelwidth{\trimwidth}
\newlength\coverspinewidth
\setlength\coverspinewidth{1.24in}

\RequirePackage[
  paperwidth=\dimexpr 2\coverpanelwidth + \coverspinewidth\relax,
  paperheight=\trimheight,
  margin=0pt,
]{geometry}

\pagestyle{empty}
\definecolor{covercolour}{HTML}{BF3F14}

\newcommand*\izz@publishermark{%
  \tikz[baseline=(mark.base)]
    \node[draw, inner sep=2pt] (mark) {\bookdata{publisher-mark}};%
}

% The environment body is the blurb on the back cover; the rest of the
% spread comes from the metadata.
\NewDocumentEnvironment{cover}{+b}{%
  \noindent
  \begin{tikzpicture}[remember picture, overlay, text=white]
    \coordinate (back) at ($(current page.west) + (0.5\coverpanelwidth, 0)$);
    \coordinate (front) at ($(current page.east) - (0.5\coverpanelwidth, 0)$);
    \fill[covercolour]
      (current page.south west) rectangle (current page.north east);

    \node[anchor=north west, text width=3.75in, font=\small, align=justify]
      at ($(back) + (-2.25in, 3.5in)$) {#1};
    \node[anchor=south west, text width=4.5in, align=flush left]
      at ($(back) + (-2.25in, -3.7in)$) {%
        {\Large\bfseries\itshape\bookdata{publisher}\par}%
        {\footnotesize\bfseries\itshape
         \bookdata{publisher-location}\par http://\bookdata{url}\par}%
      };

    \node[rotate=-90, font=\large\bfseries\itshape]
      at ($(current page.center) + (0, 1in)$) {\bookdata{short-title}};
    \node[rotate=-90] at ($(current page.center) + (0, -3.5in)$)
      {\izz@publishermark};

    \node[text=black] at ($(front) + (0, 0.6in)$) {\titleblock};
    \node at ($(front) + (0, -3.5in)$) {\izz@publishermark};
  \end{tikzpicture}%
}{}
