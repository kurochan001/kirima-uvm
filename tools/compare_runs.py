# Copyright (c) 2026 The kirima-uvm Authors
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

"""Compare two kirimasim runs test by test and list every change.

Both runs must use the same tests, inputs, runner, simulator and settings. Only
the UVM library may differ. Exit 0 means no regression, 1 a regression (or any
change with --identical) and 2 runs that cannot be compared.
"""

import argparse
import json
import re
import sys
from collections import Counter
from pathlib import Path

LIBRARY = {"uvm", "uvm_commit", "uvm_content_sha256"}
INTERNAL = re.compile(r"\(exit (?!2\))\d+\)|^exit code (?!2\b)\d+|^crashed |^timed out$")


def conditions(run):
    """Everything that must agree between the two runs."""
    settings = {k: v for k, v in run["configuration"].items() if k not in LIBRARY}
    return {"simulator": run["simulator"], "version": run["version"],
            "runner_sha256": run["runner_sha256"], **settings}


def outcome(run, test):
    """The status and reason, without the name of the library directory."""
    result = run["tests"][test]
    reason = result.get("reason", "")
    return result["status"], reason.replace(f"/uvm/{run['configuration']['uvm']}/", "/uvm/")


def classify(before, after):
    """Name a change. Every name in REGRESSIONS rejects the build."""
    if before == after:
        return "same"
    if before[0] == "pass":
        return "lost match"
    if INTERNAL.search(after[1]) and not INTERNAL.search(before[1]):
        return "new abnormal exit"
    if after[0] == "pass":
        return "fixed" if before[0] == "fail" else "newly supported"
    if before[0] == after[0]:
        return "different reason"
    return f"{before[0]} to {after[0]}"


REGRESSIONS = ("lost match", "new abnormal exit")


def compare(a, b):
    """Return {change: [(test, before, after)]} for two comparable runs."""
    for name, run in (("A", a), ("B", b)):
        if run["simulator"] != "kirimasim" or run["runner_changed"]:
            raise ValueError(f"{name}: expected a kirimasim result from an unchanged runner")
    left, right = conditions(a), conditions(b)
    different = sorted(k for k in left.keys() | right.keys() if left.get(k) != right.get(k))
    if different:
        raise ValueError(f"the runs differ in {', '.join(different)}")
    if a["tests"].keys() != b["tests"].keys():
        missing = sorted(a["tests"].keys() ^ b["tests"].keys())
        raise ValueError(f"{len(missing)} tests are in only one run, such as {missing[0]}")
    changes = {}
    for test in sorted(a["tests"]):
        inputs = [run["tests"][test].get("inputs_sha256") for run in (a, b)]
        if not inputs[0] or inputs[0] != inputs[1]:
            raise ValueError(f"{test}: missing or different input fingerprints")
        before, after = outcome(a, test), outcome(b, test)
        changes.setdefault(classify(before, after), []).append((test, before, after))
    return changes


def report(a, b, changes):
    """The summary and the details of every change, as lines of text."""
    for name, run in (("A", a), ("B", b)):
        counts = Counter(r["status"] for r in run["tests"].values())
        yield (f"{name}: UVM {run['configuration']['uvm']} "
               f"({run['configuration']['uvm_content_sha256'][:12]}), {len(run['tests'])} tests, "
               + ", ".join(f"{counts[s]} {s}" for s in ("pass", "fail", "unsupported")))
    yield f"same: {len(changes.get('same', []))}"
    for change in sorted(changes.keys() - {"same"}, key=lambda c: (c not in REGRESSIONS, c)):
        yield f"{change}: {len(changes[change])}"
        for test, before, after in changes[change]:
            yield f"  {test}"
            yield f"    A {before[0]}: {before[1]}" if before[1] else f"    A {before[0]}"
            yield f"    B {after[0]}: {after[1]}" if after[1] else f"    B {after[0]}"


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("a", type=Path, help="JSON of the official release")
    parser.add_argument("b", type=Path, help="JSON of the build to compare")
    parser.add_argument("--identical", action="store_true", help="fail on any change, as for M0")
    args = parser.parse_args()
    try:
        a, b = (json.loads(p.read_text(encoding="utf-8")) for p in (args.a, args.b))
        changes = compare(a, b)
    except (OSError, ValueError, KeyError) as error:
        parser.error(str(error))
    print("\n".join(report(a, b, changes)))
    rejected = changes.keys() - {"same"} if args.identical else changes.keys() & set(REGRESSIONS)
    return 1 if rejected else 0


if __name__ == "__main__":
    sys.exit(main())
