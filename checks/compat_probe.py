# Copyright (c) 2026 The kirima-uvm Authors
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
"""Run the compatibility probe on several libraries and compare the outputs.

The first library is the reference, normally the official release. Each other
library must give the same whole output for every seed, after its directory
is replaced by <uvm>. Exit 0 when all outputs agree and 1 otherwise.
"""

import argparse
import difflib
import os
from pathlib import Path
import subprocess
import sys

PROBE = Path(__file__).resolve().with_name("compat_probe.sv")


def run(kirimasim, library, seed, timeout):
    src = library.resolve() / "src"
    command = [kirimasim, "--timescale=1ns/1ps", "--top=compat_probe", f"+incdir+{src}",
               "-DUVM_NO_DPI", *([f"--seed={seed}"] if seed is not None else []),
               str(src / "uvm_pkg.sv"), str(PROBE)]
    result = subprocess.run(command, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                            text=True, errors="replace", timeout=timeout)
    # Diagnostics name the library relative to the working directory.
    text = result.stdout.replace(str(src), "<uvm>/src").replace(os.path.relpath(src), "<uvm>/src")
    return result.returncode, text


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("libraries", nargs="+", type=Path,
                        help="UVM trees with src/, the reference first")
    parser.add_argument("--kirimasim", default="kirimasim")
    parser.add_argument("--seed", action="append", type=int, dest="seeds",
                        help="seed to run (repeatable; default: the simulator default, 1 and 73)")
    parser.add_argument("--output", type=Path, help="directory for the outputs")
    parser.add_argument("--timeout", type=int, default=900)
    args = parser.parse_args()
    seeds = args.seeds or [None, 1, 73]
    different = 0
    for seed in seeds:
        label = "default" if seed is None else str(seed)
        reference = None
        for index, library in enumerate(args.libraries):
            code, text = run(args.kirimasim, library, seed, args.timeout)
            if args.output:
                args.output.mkdir(parents=True, exist_ok=True)
                (args.output / f"{index}-{library.name}-{label}.txt").write_text(text, encoding="utf-8")
            probes = sum(line.startswith(("PROBE ", "HOOK ", "WAKE ")) for line in text.splitlines())
            if reference is None:
                reference = (code, text)
                print(f"seed {label}: {library.name} exit {code}, {probes} probe lines")
                continue
            same = (code, text) == reference
            print(f"seed {label}: {library.name} exit {code}, {probes} probe lines, "
                  f"{'identical' if same else 'DIFFERENT'}")
            if not same:
                different += 1
                diff = difflib.unified_diff(reference[1].splitlines(), text.splitlines(),
                                            args.libraries[0].name, library.name, n=1, lineterm="")
                for line in list(diff)[:12]:
                    print("  " + line)
    return 1 if different else 0


if __name__ == "__main__":
    sys.exit(main())
