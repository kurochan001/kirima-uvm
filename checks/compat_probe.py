# Copyright (c) 2026 The kirima-uvm Authors
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
"""Run the compatibility probe on several libraries and compare the outputs.

The first library is the reference, normally the official release. Each other
library must give the same whole output for every seed, after its directory
is replaced by <uvm>. Exit 0 when all outputs agree and 1 otherwise.

kirimasim compiles and runs the probe for each seed. With --verilator, each
library is built once in a temporary directory and run with +verilator+seed+N;
lint warnings in the probe do not stop the build, and the closing statistics
lines, which hold timings, are left out of the comparison. A run that exits
with an error or prints no probe line also fails the check.
"""

import argparse
import re
import difflib
import os
from pathlib import Path
import subprocess
import sys
import tempfile

PROBE = Path(__file__).resolve().with_name("compat_probe.sv")
# Verilator closes a run with statistics such as the wall time.
VERILATOR_STATS = re.compile(r"^- (S i m u l a t i o n|Verilator:|Verilog \$finish)", re.M)


def normalized(result, src):
    # Diagnostics name the library relative to the working directory.
    text = result.stdout.replace(str(src), "<uvm>/src").replace(os.path.relpath(src), "<uvm>/src")
    return result.returncode, text


def capture(command, timeout):
    return subprocess.run(command, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                          text=True, errors="replace", timeout=timeout)


def run_kirimasim(kirimasim, library, seed, timeout):
    src = library.resolve() / "src"
    command = [kirimasim, "--timescale=1ns/1ps", "--top=compat_probe", f"+incdir+{src}",
               "-DUVM_NO_DPI", *([f"--seed={seed}"] if seed is not None else []),
               str(src / "uvm_pkg.sv"), str(PROBE)]
    return normalized(capture(command, timeout), src)


class Verilator:
    """Builds the probe once per library and runs it for each seed."""

    def __init__(self, verilator, work, timeout):
        self.verilator, self.work, self.timeout = verilator, work, timeout
        self.built = {}

    def __call__(self, library, seed):
        src = library.resolve() / "src"
        if library not in self.built:
            obj = self.work / f"obj-{len(self.built)}"
            build = capture([self.verilator, "--binary", "-j", "2", "--output-groups", "16",
                             "-CFLAGS", "-std=c++20", "-Wno-fatal", "--timescale", "1ns/1ps",
                             "--top-module", "compat_probe", f"+incdir+{src}", "-DUVM_NO_DPI",
                             str(src / "uvm_pkg.sv"), str(PROBE), "--Mdir", str(obj),
                             "-MAKEFLAGS", "OPT_FAST=-O0 OPT_SLOW=-O0"], self.timeout)
            self.built[library] = (build, obj / "Vcompat_probe")
        build, binary = self.built[library]
        if build.returncode:
            return normalized(build, src)
        code, text = normalized(capture([str(binary), *([f"+verilator+seed+{seed}"]
                                                        if seed is not None else [])],
                                        self.timeout), src)
        return code, "".join(line for line in text.splitlines(keepends=True)
                             if not VERILATOR_STATS.match(line))


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("libraries", nargs="+", type=Path,
                        help="UVM trees with src/, the reference first")
    simulator = parser.add_mutually_exclusive_group()
    simulator.add_argument("--kirimasim", default="kirimasim")
    simulator.add_argument("--verilator", help="run with this Verilator instead of kirimasim")
    parser.add_argument("--seed", action="append", type=int, dest="seeds",
                        help="seed to run (repeatable; default: the simulator default, 1 and 73)")
    parser.add_argument("--output", type=Path, help="directory for the outputs")
    parser.add_argument("--timeout", type=int, default=900)
    args = parser.parse_args()
    seeds = args.seeds or [None, 1, 73]
    different = 0
    failed = 0
    work = tempfile.TemporaryDirectory(prefix="compat-probe-")
    if args.verilator:
        run = Verilator(args.verilator, Path(work.name), args.timeout)
    else:
        run = lambda library, seed: run_kirimasim(args.kirimasim, library, seed, args.timeout)  # noqa: E731
    for seed in seeds:
        label = "default" if seed is None else str(seed)
        reference = None
        for index, library in enumerate(args.libraries):
            code, text = run(library, seed)
            if args.output:
                args.output.mkdir(parents=True, exist_ok=True)
                (args.output / f"{index}-{library.name}-{label}.txt").write_text(text, encoding="utf-8")
            probes = sum(line.startswith(("PROBE ", "HOOK ", "WAKE ")) for line in text.splitlines())
            if reference is None:
                reference = (code, text)
                print(f"seed {label}: {library.name} exit {code}, {probes} probe lines")
            else:
                same = (code, text) == reference
                print(f"seed {label}: {library.name} exit {code}, {probes} probe lines, "
                      f"{'identical' if same else 'DIFFERENT'}")
            if code or not probes:
                # A failed build or run prints the same error for every library.
                failed += 1
                print("  FAILED: the run exited with an error or printed no probe line")
                for line in text.splitlines()[-3:]:
                    print("  " + line)
            if index > 0 and not same:
                different += 1
                diff = difflib.unified_diff(reference[1].splitlines(), text.splitlines(),
                                            args.libraries[0].name, library.name, n=1, lineterm="")
                for line in list(diff)[:12]:
                    print("  " + line)
    return 1 if different or failed else 0


if __name__ == "__main__":
    sys.exit(main())
