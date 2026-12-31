# Copyright (c) 2026 The kirima-uvm Authors
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

"""Check that a patched library keeps the line numbers of every message.

UVM messages embed `__FILE__ and `__LINE__ through macros such as `uvm_info,
so their output names a line of the library. For every SystemVerilog file of
the official tree, the patched file must have the same number of lines, and
the lines that use those macros must be the same lines with the same text.
"""

import argparse
import re
import sys
from pathlib import Path

SOURCES = ("*.sv", "*.svh")
DEFINE = re.compile(r"^\s*`define\s+(\w+)")
USE = re.compile(r"`(\w+)")
BUILTIN = {"__FILE__", "__LINE__"}


def sources(tree):
    """The SystemVerilog files below src/, by path relative to the tree."""
    found = {}
    for pattern in SOURCES:
        for path in (tree / "src").rglob(pattern):
            found[path.relative_to(tree).as_posix()] = path
    return found


def read(path):
    return path.read_text(encoding="utf-8", errors="surrogateescape").splitlines()


def location_macros(tree):
    """Macros whose expansion contains `__FILE__ or `__LINE__, at any depth."""
    bodies = {}
    for path in sources(tree).values():
        lines = read(path)
        index = 0
        while index < len(lines):
            match = DEFINE.match(lines[index])
            if not match:
                index += 1
                continue
            body = [lines[index][match.end():]]
            while lines[index].rstrip().endswith("\\") and index + 1 < len(lines):
                index += 1
                body.append(lines[index])
            bodies.setdefault(match.group(1), set()).update(USE.findall("\n".join(body)))
            index += 1
    found = set(BUILTIN)
    while True:
        more = {name for name, uses in bodies.items() if name not in found and uses & found}
        if not more:
            return found
        found |= more


def message_lines(lines, macros):
    """{line number: text} of the lines that expand a location macro."""
    return {number: line for number, line in enumerate(lines, 1)
            if any(name in macros for name in USE.findall(line))}


def check(official, patched):
    """A list of problems. Empty when every message keeps its line."""
    macros = location_macros(patched) | location_macros(official)
    problems = []
    theirs = sources(patched)
    for name, path in sorted(sources(official).items()):
        if name not in theirs:
            problems.append(f"{name}: missing in the patched tree")
            continue
        before, after = read(path), read(theirs[name])
        if len(before) != len(after):
            problems.append(f"{name}: {len(before)} lines became {len(after)}")
            continue
        old, new = message_lines(before, macros), message_lines(after, macros)
        for number in sorted(old.keys() | new.keys()):
            if old.get(number) != new.get(number):
                problems.append(f"{name}:{number}: a message line changed")
    return problems


def main():
    if sys.version_info < (3, 12):
        raise SystemExit("Python 3.12 or later is required")
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("official", type=Path, help="extracted official release")
    parser.add_argument("patched", type=Path, help="patched copy of the same release")
    args = parser.parse_args()
    problems = check(args.official, args.patched)
    for problem in problems:
        print(problem)
    print(f"{len(problems)} problems")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
