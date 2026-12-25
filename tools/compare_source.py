#!/usr/bin/env python3
# Copyright (c) 2026 The kirima-uvm Authors
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
"""Compare two UVM libraries after preprocessing, token by token.

A fix patch must leave the compatible mode as it is. When both libraries give
the same tokens, a simulator compiles the same code for them, apart from file
names and line numbers, which check_lines.py covers.

    python3 tools/compare_source.py LIBRARY LIBRARY [TESTBENCH ...]

Each LIBRARY is a directory that contains src/uvm_pkg.sv. The comparison is
repeated for every set of defines that selects the DPI code. Testbenches are
preprocessed together with the package, which shows the macros that expand in
user code. Exits with status 1 when the tokens differ.
"""
import argparse
import re
import subprocess
import sys
from pathlib import Path

DEFINES = (
    (),
    ("UVM_NO_DPI",),
    ("UVM_HDL_NO_DPI",),
    ("UVM_REGEX_NO_DPI", "UVM_CMDLINE_NO_DPI"),
    ("UVM_REGEX_NO_DPI", "UVM_HDL_NO_DPI"),
)
TOKEN = re.compile(r'"(?:\\.|[^"\\])*"|\w+|\S', re.S)


def tokens(text):
    """Split preprocessed SystemVerilog; white space counts only in strings."""
    return TOKEN.findall(text)


def preprocess(library, defines, testbenches=(), verilator="verilator"):
    src = Path(library).resolve() / "src"
    command = [verilator, "-E", "-P", *(f"-D{d}" for d in defines), f"+incdir+{src}",
               str(src / "uvm_pkg.sv"), *map(str, testbenches)]
    run = subprocess.run(command, capture_output=True, text=True)
    if run.returncode:
        raise RuntimeError(f"{library}: {run.stderr.strip()[:500]}")
    # `__FILE__ holds the path of the library.
    return tokens(run.stdout.replace(str(src), "SRC"))


def first_difference(a, b):
    """The index of the first token that differs, or None."""
    for i, (x, y) in enumerate(zip(a, b)):
        if x != y:
            return i
    return None if len(a) == len(b) else min(len(a), len(b))


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("libraries", nargs=2, metavar="LIBRARY")
    parser.add_argument("testbenches", nargs="*", metavar="TESTBENCH")
    parser.add_argument("--verilator", default="verilator", help="the preprocessor")
    args = parser.parse_args(argv)
    status = 0
    for defines in DEFINES:
        a, b = (preprocess(lib, defines, args.testbenches, args.verilator) for lib in args.libraries)
        at = first_difference(a, b)
        name = " ".join(defines) or "with DPI"
        if at is None:
            print(f"{name}: the same {len(a)} tokens")
        else:
            status = 1
            print(f"{name}: token {at} differs: {' '.join(a[max(0, at - 5):at + 8])} | {' '.join(b[max(0, at - 5):at + 8])}")
    return status


if __name__ == "__main__":
    sys.exit(main())
