# Copyright (c) 2026 The kirima-uvm Authors
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

"""Measure a testbench that we did not write on one or more UVM libraries.

The testbench checks the data memory of the VeeR EL2 core with a driver, a
monitor and a scoreboard. Each loop writes and reads one random address, prints
two transactions and ten messages. bench/veer_dccm.sv describes how the files
are put together. SNAPSHOT is the directory that configs/veer.config of the
clone writes with BUILD_PATH.

Two runs that differ only in the number of loops give the cost of one loop. The
rest is the start, which includes the compilation on kirimasim. With Verilator
each library is built once in a temporary directory, and the time of the build
is given separately. The runs alternate between the libraries. All of them must
pass and print the same output. Exit 0 when they do, 1 when an output differs
and 2 when a build or a run fails.
"""

import argparse
import json
import statistics
import subprocess
import sys
import tempfile
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
from tools.measure_load import run  # noqa: E402

BENCH = Path(__file__).resolve().parent.parent / "bench/veer_dccm.sv"


def includes(veer, snapshot, library):
    directories = [library, snapshot, veer / "design/include", veer / "design/lib",
                   veer / "design/lsu", veer / "testbench/uvm/mem/hdl"]
    return [f"+incdir+{directory}" for directory in directories]


def verilate(verilator, veer, snapshot, library, directory):
    """Build the testbench and return the command that runs it and the time."""
    start = time.perf_counter()
    done = subprocess.run(
        [str(verilator), "--binary", "-j", "4", "--output-groups", "16", "-O3",
         "--converge-limit", "1000000", "-CFLAGS", "-std=c++20", "-Wno-fatal", "-Wno-lint",
         "-Wno-style", "-Wno-SYMRSVDWORD", "--top-module", "tbench_top",
         "--timescale", "1ns/1ps", "-DUVM_NO_DPI",
         *includes(veer, snapshot, "src"), str(BENCH), "--Mdir", str(directory),
         "-MAKEFLAGS", "OPT_FAST=-O2 OPT_SLOW=-O0"],
        cwd=library, capture_output=True, text=True)
    if done.returncode:
        raise RuntimeError(f"the build of {library.name} failed\n{(done.stdout + done.stderr)[-2000:]}")
    return [str(directory / "Vtbench_top")], time.perf_counter() - start


def check(result):
    """Why a run did not do its work, or an empty string."""
    if result["exit"]:
        return f"exit {result['exit']}"
    return "" if "DCCM TEST PASSED!!" in result["text"] else "the test did not pass"


def summarize(samples, loops, clock):
    low, high = (samples[count] for count in loops)
    times = [[sample[clock] for sample in group] for group in (low, high)]
    counts = [{sample["instructions"] for sample in group} for group in (low, high)]
    if any(len(values) != 1 for values in counts):
        raise ValueError("vm.instrs changes between runs")
    more = loops[1] - loops[0]
    one = (statistics.median(times[1]) - statistics.median(times[0])) / more
    result = {"loop_microseconds": one * 1e6,
              "loop_range": [(min(times[1]) - max(times[0])) / more * 1e6,
                             (max(times[1]) - min(times[0])) / more * 1e6],
              "start_seconds": statistics.median(times[0]) - one * loops[0],
              "total_seconds": statistics.median(times[1]),
              "peak_bytes": statistics.median(sample["peak_bytes"] for sample in high),
              "loop_instructions": None, "start_instructions": None}
    first, last = (values.pop() for values in counts)
    if first is not None:
        result["loop_instructions"] = (last - first) / more
        result["start_instructions"] = first - result["loop_instructions"] * loops[0]
    return result


def whole_run_ratio(samples, reference, loops, clock):
    """The longer runs against those of the reference in the same repetition.

    Other work on the machine changes the times from one repetition to the
    next. The two runs of a repetition are close in time and share its load.
    """
    pairs = zip(samples[loops[1]], reference[loops[1]], strict=True)
    ratios = [sample[clock] / other[clock] for sample, other in pairs]
    return [statistics.median(ratios), min(ratios), max(ratios)]


def table(rows, loops):
    lines = ["| Library | Build (s) | Start: instructions | Start (s) | One loop: instructions "
             f"| One loop (µs, range) | {loops[1]:,} loops (s) | Ratio by repetition (range) | Peak memory (MiB) |",
             "|---|---:|---:|---:|---:|---:|---:|---:|---:|"]
    def number(value, digits=0):
        return "–" if value is None else f"{value:,.{digits}f}"
    for name, row in rows.items():
        cells = [name, number(row["build_seconds"]), number(row["start_instructions"]),
                 number(row["start_seconds"], 3), number(row["loop_instructions"]),
                 "{:,.1f} ({:,.1f}–{:,.1f})".format(row["loop_microseconds"], *row["loop_range"]),
                 number(row["total_seconds"], 2),
                 "{:.2f} ({:.2f}–{:.2f})".format(*row["total_ratio"]), number(row["peak_bytes"] / 2**20)]
        lines.append("| " + " | ".join(cells) + " |")
    return "\n".join(lines)


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("libraries", nargs="+", type=Path,
                        help="UVM trees with src/, the reference first")
    parser.add_argument("--veer", required=True, type=Path, help="clone of Cores-VeeR-EL2")
    parser.add_argument("--snapshot", required=True, type=Path,
                        help="directory written by configs/veer.config")
    simulator = parser.add_mutually_exclusive_group(required=True)
    simulator.add_argument("--kirimasim", type=Path)
    simulator.add_argument("--verilator", type=Path)
    parser.add_argument("--loops", type=int, nargs=2, default=(100, 1100), metavar=("LOW", "HIGH"))
    parser.add_argument("--runs", type=int, default=5, help="repetitions (default: 5)")
    parser.add_argument("--clock", choices=("seconds", "cpu_seconds"), default="seconds",
                        help="wall-clock (default) or processor time for the table")
    parser.add_argument("--timeout", type=int, default=900)
    parser.add_argument("--json", type=Path, help="write every sample to this file")
    args = parser.parse_args(argv)
    libraries = {path.resolve().name: path.resolve() for path in args.libraries}
    if len(libraries) != len(args.libraries):
        parser.error("the libraries need different directory names")
    if args.runs < 1 or not 0 < args.loops[0] < args.loops[1]:
        parser.error("--runs must be at least 1 and LOW below HIGH")
    with tempfile.TemporaryDirectory(prefix="measure_dccm-") as directory:
        return measure(args, libraries, Path(directory))


def measure(args, libraries, directory):
    veer, snapshot = args.veer.resolve(), args.snapshot.resolve()
    commands, builds = {}, dict.fromkeys(libraries)
    samples = {name: {count: [] for count in args.loops} for name in libraries}
    outputs, different = {}, set()
    try:
        for name, path in libraries.items():
            if args.verilator:
                commands[name], builds[name] = verilate(args.verilator, veer, snapshot, path,
                                                        directory / name)
            else:
                commands[name] = [str(args.kirimasim.resolve()), "--top=tbench_top",
                                  "--timescale=1ns/1ps", "--stats=json", "-DUVM_NO_DPI",
                                  *includes(veer, snapshot, path / "src"), str(BENCH)]
        plan = [(name, count) for count in args.loops for name in libraries]
        for repetition in range(args.runs):
            for name, count in plan if repetition % 2 == 0 else reversed(plan):
                result = run([*commands[name], "+UVM_TESTNAME=dccm_loops_test", "+UVM_NO_RELNOTES",
                              f"+LOOPS={count}"], libraries[name], args.timeout)
                problem = check(result)
                if problem:
                    raise RuntimeError(f"{name}, {count} loops: {problem}\n{result['text'][-2000:]}")
                text = result.pop("text")
                if outputs.setdefault(count, text) != text and (name, count) not in different:
                    different.add((name, count))
                    print(f"measure_dccm: the output of {name} with {count} loops differs",
                          file=sys.stderr)
                samples[name][count].append(result)
            print(f"measure_dccm: repetition {repetition + 1} of {args.runs}", file=sys.stderr)
        reference = samples[next(iter(libraries))]
        rows = {name: {"build_seconds": builds[name], **summarize(samples[name], args.loops, args.clock),
                       "total_ratio": whole_run_ratio(samples[name], reference, args.loops, args.clock)}
                for name in libraries}
    except (RuntimeError, ValueError) as error:
        print(f"measure_dccm: {error}", file=sys.stderr)
        return 2
    print(table(rows, args.loops))
    if args.json:
        args.json.parent.mkdir(parents=True, exist_ok=True)
        args.json.write_text(json.dumps(
            {"kind": "veer-dccm", "loops": list(args.loops), "runs": args.runs, "clock": args.clock,
             "summary": rows, "output_differs": sorted(map(str, different)),
             "samples": samples}, indent=1) + "\n", encoding="utf-8")
    return 1 if different else 0


if __name__ == "__main__":
    sys.exit(main())
