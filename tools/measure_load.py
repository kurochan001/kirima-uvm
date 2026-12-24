# Copyright (c) 2026 The kirima-uvm Authors
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

"""Measure the loads of bench/uvm_load.sv on one or more libraries.

Every load runs the same design with two counts of its operation. The
difference between the two runs, divided by the difference of the counts, is
the cost of one operation; compilation, start and end cancel out. Two sizes of
what the operation searches or walks show whether its cost grows with them.

The cost is given twice. The instructions of the simulator's virtual machine
(vm.instrs of --stats=json) are the same in every run, so they show small
changes on a busy host, but an instruction can stand for much work, such as
joining strings. The time covers that work and varies: the table gives the
difference of the medians and the widest range that the samples allow.

Each repetition runs every condition once and reverses the order of the one
before, so that a slow spell of the host does not fall on one library. All
runs of a condition must print the same output, also across the libraries,
after the library directory is replaced. Exit 0 when they do, 1 when an
output differs and 2 when a run fails.
"""

import argparse
import hashlib
import json
import os
import platform
import re
import statistics
import subprocess
import sys
import tempfile
import time
from pathlib import Path

BENCH = Path(__file__).resolve().parent.parent / "bench/uvm_load.sv"

# load: (what one operation is, low count, high count, small size, large size)
LOADS = {
    "hier": ("component", 100, 1000, 10, 100),
    "item": ("item", 100, 4000, 1, 16),
    "objection": ("raise and drop", 100, 2000, 2, 8),
    "config_get": ("get", 100, 4000, 1, 64),
    "config_glob": ("get", 100, 4000, 1, 64),
    "config_set": ("set", 10, 500, 1, 2000),
    "factory": ("create", 100, 10000, 1, 64),
    "report_off": ("message", 1000, 100000, 1, None),
    "report_on": ("message", 100, 10000, 1, None),
    "analysis": ("write", 100, 20000, 1, 8),
    "pack": ("pack and unpack", 64, 16384, 64, None),
    "reg": ("write and read", 50, 1000, 1, 64),
    "env": ("item", 50, 1000, 10, None),
}
LINE = re.compile(r"^LOAD (\w+) n=(\d+) m=(\d+) ", re.MULTILINE)


def command(kirimasim, library, load, n, m):
    src = library / "src"
    return [str(kirimasim), "--timescale=1ns/1ps", "--top=uvm_load", f"+incdir+{src}",
            "-DUVM_NO_DPI", "--stats=json", str(src / "uvm_pkg.sv"), str(BENCH),
            f"+LOAD={load}", f"+N={n}", f"+M={m}", "+UVM_NO_RELNOTES"]


def split_counters(text):
    """Split the final counter line of --stats=json from the output."""
    body, _, last = text.rstrip("\n").rpartition("\n")
    try:
        count = json.loads(last)["vm.instrs"]
    except (ValueError, KeyError, TypeError):
        return text, None
    return body + "\n", count


def run(arguments, library, timeout):
    """Run once. Return the time, processor time, peak memory and output."""
    with tempfile.TemporaryDirectory() as directory, tempfile.TemporaryFile() as output:
        start = time.perf_counter()
        process = subprocess.Popen(arguments, cwd=directory, stdout=output,
                                   stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL)
        while True:
            pid, status, usage = os.wait4(process.pid, os.WNOHANG)
            if pid:
                break
            if time.perf_counter() - start > timeout:
                process.kill()
                os.wait4(process.pid, 0)
                process.returncode = -9
                raise RuntimeError("timed out: " + " ".join(arguments))
            time.sleep(0.002)
        elapsed = time.perf_counter() - start
        process.returncode = os.waitstatus_to_exitcode(status)
        output.seek(0)
        text = output.read().decode("utf-8", errors="replace")
    # Messages name the library by its absolute path or relative to the run,
    # and the simulator's first line repeats the include directory, which has
    # no slash after src.
    text = re.sub(r"[^\s\"'(]*" + re.escape(library.name) + r"/src(?=/|\s|$)", "<uvm>/src", text,
                  flags=re.MULTILINE)
    text, instructions = split_counters(text)
    peak = usage.ru_maxrss * (1 if sys.platform == "darwin" else 1024)
    return {"exit": process.returncode, "instructions": instructions, "seconds": elapsed,
            "cpu_seconds": usage.ru_utime + usage.ru_stime, "peak_bytes": peak, "text": text}


def check(result, load, n, m):
    """Why a run did not do its work, or an empty string."""
    if result["exit"]:
        return f"exit {result['exit']}"
    if not isinstance(result["instructions"], int):
        return "no vm.instrs counter"
    if LINE.findall(result["text"]) != [(load, str(n), str(m))]:
        return "no LOAD line"
    for severity in ("UVM_ERROR", "UVM_FATAL"):
        if not re.search(rf"^{severity} :\s+0$", result["text"], re.MULTILINE):
            return f"{severity} is not 0"
    return ""


def conditions(names):
    """(load, count, size) for every run of one library."""
    result = []
    for name in names:
        _, low, high, small, large = LOADS[name]
        result += [(name, n, m) for m in (small, large) if m is not None for n in (low, high)]
    return result


def summarize(samples, names, libraries, key):
    """The cost of one operation by load, size and library."""
    rows = []
    for name in names:
        unit, low, high, small, large = LOADS[name]
        for m in (small, large):
            if m is None:
                continue
            row = {"load": name, "operation": unit, "size": m, "counts": [low, high],
                   "libraries": {}}
            for library in libraries:
                a, b = ([s[key] for s in samples[library][name, n, m]] for n in (low, high))
                middle = statistics.median(b) - statistics.median(a)
                counts = [{s["instructions"] for s in samples[library][name, n, m]}
                          for n in (low, high)]
                if any(len(values) != 1 for values in counts):
                    raise ValueError(f"{library} {name}: vm.instrs changes between runs")
                row["libraries"][library] = {
                    "instructions": (counts[1].pop() - counts[0].pop()) / (high - low),
                    "microseconds": middle / (high - low) * 1e6,
                    # The widest reading that the samples allow.
                    "range": [(min(b) - max(a)) / (high - low) * 1e6,
                              (max(b) - min(a)) / (high - low) * 1e6],
                    "median_seconds": [statistics.median(a), statistics.median(b)]}
            rows.append(row)
    return rows


def table(rows, libraries):
    head = ["Load", "Operation", "Size"]
    for name in libraries:
        head += [f"{name}: instructions", f"{name}: µs (range)"]
    if len(libraries) == 2:
        head += ["Instruction ratio", "Time ratio"]
    lines = ["| " + " | ".join(head) + " |", "|---|---|" + "---:|" * (len(head) - 2)]
    for row in rows:
        values = [row["libraries"][name] for name in libraries]
        cells = [row["load"], row["operation"], f"{row['size']:,}"]
        for v in values:
            cells += [f"{v['instructions']:,.0f}",
                      f"{v['microseconds']:,.1f} ({v['range'][0]:,.1f}–{v['range'][1]:,.1f})"]
        if len(values) == 2:
            for key in ("instructions", "microseconds"):
                old, new = (v[key] for v in values)
                cells.append(f"{old / new:.2f}" if new > 0 else "–")
        lines.append("| " + " | ".join(cells) + " |")
    return "\n".join(lines)


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("libraries", nargs="+", type=Path,
                        help="UVM trees with src/, the reference first")
    parser.add_argument("--kirimasim", required=True, type=Path)
    parser.add_argument("--load", action="append", choices=sorted(LOADS), dest="loads",
                        help="load to run (repeatable; default: all)")
    parser.add_argument("--runs", type=int, default=5, help="repetitions (default: 5)")
    parser.add_argument("--clock", choices=("seconds", "cpu_seconds"), default="seconds",
                        help="wall-clock (default) or processor time for the table")
    parser.add_argument("--timeout", type=int, default=900)
    parser.add_argument("--json", type=Path, help="write every sample to this file")
    args = parser.parse_args(argv)
    libraries = {path.resolve().name: path.resolve() for path in args.libraries}
    if len(libraries) != len(args.libraries):
        parser.error("the libraries need different directory names")
    if args.runs < 1:
        parser.error("--runs must be at least 1")
    kirimasim = args.kirimasim.resolve()
    names = [name for name in LOADS if args.loads is None or name in args.loads]
    plan = [(library, *condition) for condition in conditions(names) for library in libraries]
    samples = {library: {} for library in libraries}
    outputs, different = {}, set()
    for repetition in range(args.runs):
        for library, *condition in plan if repetition % 2 == 0 else reversed(plan):
            condition = tuple(condition)
            try:
                result = run(command(kirimasim, libraries[library], *condition),
                             libraries[library], args.timeout)
                problem = check(result, *condition)
            except RuntimeError as error:
                result, problem = {"text": str(error)}, "timeout"
            if problem:
                print(f"measure_load: {library} {condition}: {problem}\n{result['text'][-2000:]}",
                      file=sys.stderr)
                return 2
            text = result.pop("text")
            if outputs.setdefault(condition, text) != text and (library, condition) not in different:
                different.add((library, condition))
                print(f"measure_load: the output of {library} {condition} differs", file=sys.stderr)
            samples[library].setdefault(condition, []).append(result)
        print(f"measure_load: repetition {repetition + 1} of {args.runs}", file=sys.stderr)
    try:
        rows = summarize(samples, names, list(libraries), args.clock)
    except ValueError as error:
        print(f"measure_load: {error}", file=sys.stderr)
        return 2
    print(table(rows, list(libraries)))
    if args.json:
        version = subprocess.run([str(kirimasim), "--version"], capture_output=True, text=True)
        record = {"kind": "uvm-load", "simulator": version.stdout.strip().splitlines()[:1],
                  "binary_sha256": hashlib.sha256(kirimasim.read_bytes()).hexdigest(),
                  "bench_sha256": hashlib.sha256(BENCH.read_bytes()).hexdigest(),
                  "host": {"system": platform.platform(), "machine": platform.machine(),
                           "processors": os.cpu_count()},
                  "clock": args.clock, "runs": args.runs, "summary": rows,
                  "output_differs": sorted(f"{lib} {cond}" for lib, cond in different),
                  "samples": {library: [{"load": c[0], "n": c[1], "m": c[2], "runs": s}
                                        for c, s in by_condition.items()]
                              for library, by_condition in samples.items()}}
        args.json.parent.mkdir(parents=True, exist_ok=True)
        args.json.write_text(json.dumps(record, indent=1) + "\n", encoding="utf-8")
    return 1 if different else 0


if __name__ == "__main__":
    sys.exit(main())
