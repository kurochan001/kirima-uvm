# Copyright (c) 2026 The kirima-uvm Authors
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

"""Compare two kirimasim runs test by test and list every change.

Both runs must use the same tests, inputs, runner, simulator and settings. Only
the UVM library may differ. Exit 0 means the selected checks passed, 1 a
regression or an unexpected change, and 2 runs that cannot be compared.
"""

import argparse
import json
import re
import sys
from collections import Counter
from pathlib import Path

LIBRARY = {"uvm", "uvm_commit", "uvm_content_sha256"}
SHA256 = re.compile(r"[0-9a-f]{64}")
STATUSES = ("pass", "fail", "unsupported")
# Only the runner's prefix describes the exit. Observed output may itself
# contain text such as "(exit 3)". Exit 2 is a normal design rejection.
ABNORMAL = re.compile(
    r"output differs \(exit (?!2\))-?\d+\)|exit code (?!2\b)-?\d+\b|"
    r"crashed \(signal \d+\)|timed out$|unexpected nonzero exit code$"
)
WRONG_DIAGNOSTIC = ("no error matches ", "no message matches ")


def validate(name, run):
    """Check the evidence required even when both files omit the same field."""
    if (not isinstance(run, dict) or run.get("simulator") != "kirimasim"
            or run.get("runner_changed") is not False):
        raise ValueError(f"{name}: expected a kirimasim result from an unchanged runner")
    config = run.get("configuration")
    if not isinstance(config, dict) or not isinstance(config.get("uvm"), str) or not config["uvm"]:
        raise ValueError(f"{name}: missing UVM version")
    if not isinstance(run.get("version"), str) or not run["version"]:
        raise ValueError(f"{name}: missing simulator version")
    for source, key in ((run, "runner_sha256"), (config, "binary_sha256"),
                        (config, "uvm_content_sha256")):
        if not isinstance(source.get(key), str) or not SHA256.fullmatch(source[key]):
            raise ValueError(f"{name}: missing or invalid {key}")
    if type(config.get("timeout_seconds")) is not int or config["timeout_seconds"] < 1:
        raise ValueError(f"{name}: missing or invalid timeout_seconds")
    if "seed" in config and type(config["seed"]) is not int:
        raise ValueError(f"{name}: invalid seed")
    if not isinstance(run.get("tests"), dict) or not run["tests"]:
        raise ValueError(f"{name}: expected a nonempty set of tests")
    for test, result in run["tests"].items():
        if not test or not isinstance(result, dict) or result.get("status") not in STATUSES:
            raise ValueError(f"{name}: {test}: invalid test or status")
        reason = result.get("reason", "")
        if not isinstance(reason, str) or (result["status"] == "fail" and not reason):
            raise ValueError(f"{name}: {test}: missing or invalid reason")
        fingerprint = result.get("inputs_sha256")
        if (result.get("inputs_changed") or not isinstance(fingerprint, str)
                or not SHA256.fullmatch(fingerprint)):
            raise ValueError(f"{name}: {test}: changed or invalid input fingerprints")


def conditions(run):
    """Everything that must agree between the two runs."""
    settings = {f"configuration.{k}": v for k, v in run["configuration"].items() if k not in LIBRARY}
    return {"version": run["version"], "runner_sha256": run["runner_sha256"], **settings}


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
    if after[0] == "pass":
        return "fixed" if before[0] == "fail" else "newly supported"
    if after[0] == "fail":
        new_exit = ABNORMAL.match(after[1])
        old_exit = ABNORMAL.match(before[1]) if before[0] == "fail" else None
        if new_exit and (not old_exit or new_exit[0] != old_exit[0]):
            return "new abnormal exit"
        if after[1].startswith(WRONG_DIAGNOSTIC):
            return "wrong diagnostic"
    if before[0] == after[0]:
        return "different reason"
    return f"{before[0]} to {after[0]}"


REGRESSIONS = ("lost match", "new abnormal exit", "wrong diagnostic")


def compare(a, b):
    """Return {change: [(test, before, after)]} for two comparable runs."""
    for name, run in (("A", a), ("B", b)):
        validate(name, run)
    left, right = conditions(a), conditions(b)
    different = sorted(k for k in left.keys() | right.keys()
                       if k not in left or k not in right or left[k] != right[k])
    if different:
        raise ValueError(f"the runs differ in {', '.join(different)}")
    if a["tests"].keys() != b["tests"].keys():
        missing = sorted(a["tests"].keys() ^ b["tests"].keys())
        raise ValueError(f"{len(missing)} tests are in only one run, such as {missing[0]}")
    changes = {}
    for test in sorted(a["tests"]):
        if a["tests"][test]["inputs_sha256"] != b["tests"][test]["inputs_sha256"]:
            raise ValueError(f"{test}: different input fingerprints")
        before, after = outcome(a, test), outcome(b, test)
        changes.setdefault(classify(before, after), []).append((test, before, after))
    return changes


def report(a, b, changes):
    """The summary and the details of every change, as lines of text."""
    for name, run in (("A", a), ("B", b)):
        counts = Counter(r["status"] for r in run["tests"].values())
        yield (f"{name}: UVM {run['configuration']['uvm']} "
               f"({run['configuration']['uvm_content_sha256'][:12]}), {len(run['tests'])} tests, "
               + ", ".join(f"{counts[s]} {s}" for s in STATUSES))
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
    parser.add_argument("--expect-count", type=int, metavar="N",
                        help="require N tests even if both runs omit the same tests")
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--identical", action="store_true", help="fail on any verdict or reason change")
    mode.add_argument("--expect-fix", action="append", metavar="ID",
                      help="require exactly these fail-to-pass changes and no others (repeatable)")
    parser.add_argument("--expect-reason", action="append", metavar="ID",
                        help="with --expect-fix, also require exactly these failing tests to "
                             "fail with a different, normal reason (repeatable)")
    parser.add_argument("--expect-unsupported", action="append", metavar="ID",
                        help="with --expect-fix, also require exactly these failing tests to "
                             "become unsupported (repeatable)")
    args = parser.parse_args()
    for option in ("expect_reason", "expect_unsupported"):
        if getattr(args, option) and not args.expect_fix:
            parser.error(f"--{option.replace('_', '-')} needs --expect-fix")
    try:
        a, b = (json.loads(p.read_text(encoding="utf-8")) for p in (args.a, args.b))
        changes = compare(a, b)
        if args.expect_count is not None and len(a["tests"]) != args.expect_count:
            raise ValueError(f"expected {args.expect_count} tests, found {len(a['tests'])}")
        expected = set(args.expect_fix or [])
        reasons = set(args.expect_reason or [])
        unsupported = set(args.expect_unsupported or [])
        twice = (expected & reasons) | (expected & unsupported) | (reasons & unsupported)
        if twice:
            raise ValueError(f"expected to change in two ways: {', '.join(sorted(twice))}")
        missing = (expected | reasons | unsupported) - a["tests"].keys()
        if missing:
            raise ValueError(f"expected test not in the runs: {', '.join(sorted(missing))}")
    except (OSError, ValueError, KeyError) as error:
        parser.error(str(error))
    print("\n".join(report(a, b, changes)))
    if expected:
        fixed = {test for test, *_ in changes.get("fixed", [])}
        changed = {test for test, *_ in changes.get("different reason", [])}
        stopped = {test for test, *_ in changes.get("fail to unsupported", [])}
        allowed = {"same", "fixed", "different reason", "fail to unsupported"}
        if (fixed, changed, stopped) != (expected, reasons, unsupported) or changes.keys() - allowed:
            print("expected only these fixes: " + ", ".join(sorted(expected)), file=sys.stderr)
            if reasons or changed:
                print("and these changed reasons: " + ", ".join(sorted(reasons)), file=sys.stderr)
            if unsupported or stopped:
                print("and these newly unsupported tests: " + ", ".join(sorted(unsupported)),
                      file=sys.stderr)
            return 1
        return 0
    rejected = changes.keys() - {"same"} if args.identical else changes.keys() & set(REGRESSIONS)
    return 1 if rejected else 0


if __name__ == "__main__":
    sys.exit(main())
