# Copyright (c) 2026 The kirima-uvm Authors
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

"""List the object creations, forks and random calls of a UVM source tree.

A performance patch must not change how many objects are created, the order
of process starts or the random calls of the official release, because these
move the random state and the scheduling that the output depends on. This
ledger gives each such site of the official source with its enclosing class
and routine, and whether it lies between get_randstate and set_randstate of
the same routine, where its effect on the random state is undone.

The scan reads lines, not a parse tree. It removes comments and strings,
follows class, function, task and `define bodies, and records:

  new        a class construction, such as x = new(...) or T::type_id::create
             inside a macro body is not counted (create calls new itself)
  array      a dynamic array allocation, new[...]
  super      a call of the base class constructor, super.new(...)
  fork       a fork statement, not wait fork or disable fork
  random     $urandom, $random, randomize(), srandom or $dist_*
  randstate  get_randstate or set_randstate
"""

import argparse
import csv
import re
import sys
from pathlib import Path

PATTERNS = (
    ("super", re.compile(r"\bsuper\s*\.\s*new\b")),
    ("array", re.compile(r"\bnew\s*\[")),
    ("new", re.compile(r"(?<![\w.])new\b(?!\s*\[)")),
    ("fork", re.compile(r"(?<!disable )(?<!wait )\bfork\b")),
    ("random", re.compile(r"\$urandom(?:_range)?\b|\$random\b|\$dist_\w+|\brandomize\s*\(|\bsrandom\s*\(")),
    ("randstate", re.compile(r"\b(?:get|set)_randstate\s*\(")),
)
CLASS = re.compile(r"^\s*(?:virtual\s+|interface\s+)?class\s+(\w+)")
ROUTINE = re.compile(r"^\s*(?:(?:virtual|static|protected|local|pure|extern|automatic)\s+)*"
                     r"(function|task)\b(.*)")
NAME = re.compile(r"(?:(\w+)\s*::\s*)?(\w+)\s*(?:\(|;|$)")
DEFINE = re.compile(r"^\s*`define\s+(\w+)")
STRING = re.compile(r'"(?:\\.|[^"\\])*"')
FIELDS = ("file", "line", "kind", "class", "routine", "restored", "text")


def code_lines(text):
    """Lines without comments and string contents, keeping line numbers."""
    text = re.sub(r"/\*.*?\*/", lambda m: "\n" * m.group().count("\n"), text, flags=re.S)
    lines = []
    for line in text.split("\n"):
        line = STRING.sub('""', line)
        lines.append(line.split("//", 1)[0])
    return lines


def routine_name(rest):
    """The routine and an explicit class scope from the text after function or task."""
    rest = re.sub(r"\s*\(.*", "(", rest)
    match = None
    for match in NAME.finditer(rest):
        if match.group(0).rstrip().endswith(("(", ";")) or match.end() == len(rest):
            break
    if match is None:
        return None, None
    return match.group(1), match.group(2)


def scan(path, relative):
    rows = []
    cls = routine = macro = None
    scope = None
    saved = False
    text = path.read_text(encoding="utf-8", errors="replace")
    raw = text.split("\n")
    lines = code_lines(text)
    for number, line in enumerate(lines, 1):
        define = DEFINE.match(line)
        if define:
            macro = define.group(1)
        if macro is None:
            match = CLASS.match(line)
            if match:
                cls = match.group(1)
            match = ROUTINE.match(line)
            if match and not re.search(r"\b(?:extern|pure)\b|import\s+\"DPI", line):
                scope, routine = routine_name(match.group(2))
                saved = False
        context_class = scope or cls or ""
        context_routine = f"`{macro}" if macro else (routine or "")
        for kind, pattern in PATTERNS:
            for _ in pattern.finditer(line):
                if kind == "new" and re.search(r"\b(?:function\s+(?:\w+\s*::\s*)?|endfunction\s*:\s*)new\b", line):
                    continue
                if kind == "new" and (re.search(r"\bsuper\s*\.\s*new\b", line)
                                      and len(PATTERNS[2][1].findall(line)) == 1):
                    continue
                if kind == "randstate" and re.search(r"=\s*[\w.]*get_randstate", line):
                    saved = True
                restored = "yes" if saved and kind != "randstate" and not macro else ""
                rows.append({"file": relative, "line": number, "kind": kind,
                             "class": context_class, "routine": context_routine,
                             "restored": restored, "text": " ".join(raw[number - 1].split())[:120]})
                if kind == "randstate" and "set_randstate" in line:
                    saved = False
        if macro is not None and not line.rstrip().endswith("\\"):
            macro = None
        if macro is None and re.match(r"^\s*end(?:function|task)\b", line):
            routine = scope = None
            saved = False
        if macro is None and re.match(r"^\s*endclass\b", line):
            cls = None
    return rows


def ledger(tree):
    rows = []
    paths = sorted(p for p in (tree / "src").rglob("*") if p.suffix in (".sv", ".svh"))
    for path in paths:
        rows.extend(scan(path, path.relative_to(tree).as_posix()))
    return rows


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("tree", type=Path, help="extracted UVM release, such as third_party/uvm/2020.3.2")
    parser.add_argument("--csv", type=Path, help="write the ledger here instead of a summary")
    args = parser.parse_args()
    rows = ledger(args.tree)
    if args.csv:
        with args.csv.open("w", encoding="utf-8", newline="") as stream:
            writer = csv.DictWriter(stream, FIELDS, lineterminator="\n")
            writer.writeheader()
            writer.writerows(rows)
    counts = {}
    for row in rows:
        key = (row["kind"], "macro" if row["routine"].startswith("`") else "code", row["restored"])
        counts[key] = counts.get(key, 0) + 1
    for (kind, where, restored), count in sorted(counts.items()):
        print(f"{kind:10} {where:6} {'restored' if restored else '':9} {count}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
