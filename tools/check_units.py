# /// script
# requires-python = ">=3.11"
# ///
r"""Check the content files of the bilingual chapters without running LaTeX.

Usage: uv run tools/check_units.py

Run it from the repository root. It reads the chapters that izziyah.tex
sets with \bilingual and prints every problem it finds as
file:line: message, then exits non-zero if there was any.

The build reports the same problems, but one chapter or one error at a
time and after a minute of typesetting; this reports all of them in one
pass.
"""

import re
import sys
from dataclasses import dataclass, field
from pathlib import Path

MAIN = Path("izziyah.tex")
TERMS = Path("terms.tex")
CONTENT = Path("content")
LANGUAGES = {"en": "English", "ar": "Arabic"}
HEADINGS = {"chapter", "section", "closing"}
LISTS = {"enumerate", "itemize"}

MARKER = re.compile(r"\\(chapter|section|closing|unit)\s*\{([^{}]*)\}")
ENVIRONMENT = re.compile(r"\\(begin|end)\s*\{([^{}]*)\}")
TERM = re.compile(r"\\[Tt]erms?(?![A-Za-z])\*?\s*(?:\[([^\]]*)\])?\s*\{([^{}]*)\}")
TERM_TRANSLIT = re.compile(r"\\termtranslit\s*\{([^{}]*)\}")
ESCAPED = re.compile(r"\\[\\{}%]")
COMMENT = re.compile(r"%.*")


@dataclass
class Unit:
    kind: str
    id: str
    line: int
    syncs: list[int] = field(default_factory=list)


@dataclass
class Side:
    path: Path
    units: dict[str, Unit] = field(default_factory=dict)


problems: list[tuple[str, int, str]] = []


def problem(path: Path, line: int, message: str) -> None:
    problems.append((path.as_posix(), line, message))


def bare(line: str) -> str:
    """The line without escaped characters, its comment and outer space."""
    return COMMENT.sub("", ESCAPED.sub("  ", line)).strip()


def read_terms() -> dict[str, set[str]]:
    """The fields of every entry of the terminology table, by key."""
    terms: dict[str, set[str]] = {}
    fields: set[str] = set()
    for line in TERMS.read_text(encoding="utf-8").splitlines():
        if entry := re.match(r"\\defterm\s*\{([^{}]*)\}", line):
            fields = terms.setdefault(entry.group(1), set())
        elif name := re.match(r"\s+([\w-]+)\s*=", line):
            fields.add(name.group(1))
    return terms


def check_terms(path: Path, n: int, text: str, terms: dict[str, set[str]]) -> None:
    uses = [(m.group(2), m.group(1)) for m in TERM.finditer(text)]
    uses += [(m.group(1), None) for m in TERM_TRANSLIT.finditer(text)]
    for key, form in uses:
        if key not in terms:
            problem(path, n, f"unknown term '{key}'; define it in {TERMS}")
        elif form and form not in terms[key]:
            problem(path, n, f"term '{key}' has no form '{form}' in {TERMS}")


class Nesting:
    """Braces and environments open in one side of a chapter.

    A unit must close what it opens, except a list, which may run on to
    the next heading.
    """

    def __init__(self, path: Path) -> None:
        self.path = path
        self.braces: list[int] = []
        self.environments: list[tuple[str, int]] = []

    def inside(self) -> bool:
        """Inside a group, or an environment other than a list."""
        return bool(self.braces) or any(e not in LISTS for e, _ in self.environments)

    def feed(self, n: int, text: str) -> None:
        for token in re.finditer(r"\\(?:begin|end)\s*\{[^{}]*\}|[{}]", text):
            if token.group() == "{":
                self.braces.append(n)
            elif token.group() == "}":
                if self.braces:
                    self.braces.pop()
                else:
                    problem(self.path, n, "closing brace without an opening one")
            else:
                self.environment(n, *ENVIRONMENT.match(token.group()).groups())

    def environment(self, n: int, command: str, name: str) -> None:
        if command == "begin":
            self.environments.append((name, n))
        elif self.environments and self.environments[-1][0] == name:
            self.environments.pop()
        elif self.environments:
            opened, line = self.environments[-1]
            problem(self.path, n,
                    f"\\end{{{name}}} closes \\begin{{{opened}}} of line {line}")
        else:
            problem(self.path, n, f"\\end{{{name}}} without \\begin{{{name}}}")

    def close(self, unit: Unit, lists_too: bool) -> None:
        """Ends a stretch of `unit`, and with `lists_too` its run of lists."""
        for line in self.braces:
            problem(self.path, line,
                    f"brace opened here is not closed in unit '{unit.id}'")
        self.braces = []
        kept = []
        for name, line in self.environments:
            if name in LISTS and not lists_too:
                kept.append((name, line))
            else:
                problem(self.path, line, f"\\begin{{{name}}} is not closed"
                        + ("" if name in LISTS else f" in unit '{unit.id}'"))
        self.environments = kept


def read_side(language: str, name: str, terms: dict[str, set[str]],
              seen: dict[str, str]) -> Side:
    path = CONTENT / language / f"{name}.tex"
    side = Side(path)
    if not path.exists():
        problem(path, 1, "content file not found")
        return side
    nesting = Nesting(path)
    unit = None
    for n, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        text = bare(line)
        marker = MARKER.search(text)
        if marker and (marker.group() != text or line[:1].isspace()):
            problem(path, n, f"\\{marker.group(1)}{{{marker.group(2)}}} must stand "
                    "at the start of a line of its own")
        elif marker:
            if unit:
                nesting.close(unit, lists_too=marker.group(1) in HEADINGS)
            unit = Unit(marker.group(1), marker.group(2), n)
            where = f"{path.as_posix()}:{n}"
            if unit.id in seen:
                problem(path, n, f"unit '{unit.id}' is defined twice "
                        f"(first at {seen[unit.id]})")
            else:
                seen[unit.id] = where
                side.units[unit.id] = unit
        elif unit is None:
            if text:
                problem(path, n, "text before the first unit")
        elif text == "\\sync":
            if unit.kind in HEADINGS or nesting.inside():
                problem(path, n, "\\sync inside a title, a group or an environment "
                        "other than a list")
            else:
                unit.syncs.append(n)
                nesting.close(unit, lists_too=False)
        else:
            if re.search(r"\\sync(?![A-Za-z])", text):
                problem(path, n, "\\sync must stand on a line of its own")
            nesting.feed(n, text)
            check_terms(path, n, text, terms)
    if unit:
        nesting.close(unit, lists_too=True)
    return side


def pair(sides: dict[str, Side]) -> None:
    en, ar = sides["en"], sides["ar"]
    for id, unit in en.units.items():
        if id not in ar.units:
            problem(en.path, unit.line,
                    f"unit '{id}' has no Arabic side; add it to {ar.path.as_posix()}")
    for id, a in ar.units.items():
        e = en.units.get(id)
        if e is None:
            problem(ar.path, a.line,
                    f"unit '{id}' has no English side; add it to {en.path.as_posix()}")
        elif e.kind != a.kind:
            problem(en.path, e.line,
                    f"unit '{id}' is a \\{e.kind} here but a \\{a.kind} "
                    f"at {ar.path.as_posix()}:{a.line}")
        elif len(e.syncs) != len(a.syncs):
            problem(en.path, (e.syncs or [e.line])[0],
                    f"unit '{id}' has {len(e.syncs)} \\sync here but {len(a.syncs)} "
                    f"at {ar.path.as_posix()}:{(a.syncs or [a.line])[0]}")


def main() -> int:
    terms = read_terms()
    chapters = re.findall(r"^\\bilingual\s*\{([^{}]*)\}",
                          MAIN.read_text(encoding="utf-8"), re.MULTILINE)
    seen: dict[str, dict[str, str]] = {language: {} for language in LANGUAGES}
    units = 0
    for name in chapters:
        sides = {language: read_side(language, name, terms, seen[language])
                 for language in LANGUAGES}
        pair(sides)
        units += len(sides["ar"].units)
    for path, line, message in sorted(problems):
        print(f"{path}:{line}: {message}")
    summary = f"{units} units in {len(chapters)} chapters"
    if problems:
        print(f"check_units: {len(problems)} problems in {summary}", file=sys.stderr)
        return 1
    print(f"check_units: {summary}, no problems", file=sys.stderr)
    return 0


if __name__ == "__main__":
    sys.exit(main())
