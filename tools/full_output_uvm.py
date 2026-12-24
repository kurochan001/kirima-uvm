# Copyright (c) 2026 The kirima-uvm Authors
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

"""Capture whole outputs with another library and compare them strictly.

capture runs the suite's tools/full_output.py capture after the suite's
tools/run_with_uvm.py has selected the library of --lock, as a full run does,
so the suite and its runner stay unchanged. Without --lock it captures the
pinned official release. Arguments after -- go to full_output.py capture.

compare reads two captures of the same simulator, version, seed and runner.
The configurations may differ only in the library. Library paths are compared
with the version directory replaced, because messages print __FILE__. Every
test must have the same status, inputs and output. The suite does not capture
its tests of illegal designs, and it lists a test that printed nothing without
its status. --expect-count checks the number of captured and listed tests, so
that a gap common to both captures cannot pass. Exit 0 when everything is
identical, 1 for any difference and 2 when the captures cannot be compared.
"""

import argparse
import hashlib
import json
import re
import sys
from pathlib import Path

LIBRARY_KEYS = {"uvm", "uvm_commit", "uvm_content_sha256"}
SHA256 = re.compile(r"[0-9a-f]{64}")


def capture(suite, lock, arguments):
    """Run full_output.py capture of the suite with the library of lock."""
    tools = suite.resolve() / "tools"
    sys.path.insert(0, str(tools))
    import full_output
    import run_with_uvm
    if lock is not None:
        version = run_with_uvm.use_lock(lock.resolve())["version"]
        print(f"full_output_uvm: capture with UVM {version}", file=sys.stderr)
    return full_output.main(["capture", *arguments])


def load(directory):
    path = directory / "index.json"
    data = json.loads(path.read_text(encoding="utf-8"))
    if (not isinstance(data, dict) or data.get("kind") != "full-output-capture"
            or not isinstance(data.get("tests"), dict)):
        raise ValueError(f"{directory}: not a capture")
    return data


def output(directory, name, entry, library):
    path = directory / (name + ".txt")
    if not path.resolve().is_relative_to(directory.resolve()) or not path.is_file():
        raise ValueError(f"{path}: missing capture file")
    data = path.read_bytes()
    if hashlib.sha256(data).hexdigest() != entry.get("sha256"):
        raise ValueError(f"{path}: output does not match the capture index")
    return data.decode("utf-8").replace(f"/third_party/uvm/{library}/", "/third_party/uvm/<uvm>/")


def inputs(entry):
    value = entry.get("inputs_sha256")
    if isinstance(value, str) and SHA256.fullmatch(value) and not entry.get("inputs_changed"):
        return value
    return None


def first_difference(a, b):
    left, right = a.splitlines(), b.splitlines()
    for number, (x, y) in enumerate(zip(left, right), 1):
        if x != y:
            return number, x[:200], y[:200]
    number = min(len(left), len(right)) + 1
    pick = lambda lines: lines[number - 1][:200] if len(lines) >= number else None  # noqa: E731
    return number, pick(left), pick(right)


def comparable(a, b):
    """Raise ValueError unless only the library differs between two captures."""
    for key in ("simulator", "version", "seed", "runner_sha256"):
        if a.get(key) != b.get(key):
            raise ValueError(f"the captures differ in {key}: {a.get(key)!r}, {b.get(key)!r}")
    left, right = a.get("configuration", {}), b.get("configuration", {})
    keys = {k for k in (left.keys() | right.keys()) - LIBRARY_KEYS if left.get(k) != right.get(k)}
    if keys:
        raise ValueError(f"the configurations differ in {', '.join(sorted(keys))}")
    if not isinstance(a.get("uvm"), str) or not isinstance(b.get("uvm"), str):
        raise ValueError("a capture does not name its library")


def compare(base_dir, other_dir, expected=None):
    """Return (comparison, differences). Raise ValueError if incomparable."""
    a, b = load(base_dir), load(other_dir)
    comparable(a, b)
    silent = a.get("without_output")
    if not isinstance(silent, list) or not isinstance(b.get("without_output"), list):
        raise ValueError("a capture does not list the tests without output")
    for name, data in ((base_dir, a), (other_dir, b)):
        count = len(data["tests"]) + len(data["without_output"])
        if not data["tests"] or (expected is not None and count != expected):
            raise ValueError(f"{name}: {count} tests, {len(data['tests'])} with output"
                             + (f"; expected {expected}" if expected is not None else ""))
    differences = {}
    if a.get("without_output") != b.get("without_output"):
        differences["(tests without output)"] = "the lists differ"
    for name in sorted(a["tests"].keys() | b["tests"].keys()):
        if name not in a["tests"] or name not in b["tests"]:
            differences[name] = "missing in " + ("base" if name not in a["tests"] else "other")
            continue
        x, y = a["tests"][name], b["tests"][name]
        if inputs(x) is None or inputs(x) != inputs(y):
            differences[name] = "inputs differ or are unverified"
        elif x.get("status") != y.get("status"):
            differences[name] = f"status {x.get('status')} became {y.get('status')}"
        else:
            left = output(base_dir, name, x, a["uvm"])
            right = output(other_dir, name, y, b["uvm"])
            if left != right:
                number, old, new = first_difference(left, right)
                differences[name] = f"line {number}: {old!r} became {new!r}"
    summary = {"base": a["uvm"], "other": b["uvm"], "without_output": len(silent),
               "tests": len(a["tests"].keys() | b["tests"].keys())}
    return summary, differences


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    commands = parser.add_subparsers(dest="command", required=True)
    cap = commands.add_parser("capture", help="capture with the library of a lock",
                              usage="%(prog)s SUITE [--lock LOCK] -- ARGUMENTS OF full_output.py capture")
    cap.add_argument("suite", type=Path, help="kirimasim-uvm-tests checkout")
    cap.add_argument("--lock", type=Path, help="lock written by prepare_build.py")
    cmp_ = commands.add_parser("compare", help="compare two captures strictly")
    cmp_.add_argument("base", type=Path)
    cmp_.add_argument("other", type=Path)
    cmp_.add_argument("--expect-count", type=int, metavar="N",
                      help="number of tests that each capture must cover, with or without output")
    argv = list(sys.argv[1:] if argv is None else argv)
    # The arguments after -- belong to full_output.py capture.
    split = argv.index("--") if "--" in argv else len(argv)
    args = parser.parse_args(argv[:split])
    if args.command == "capture":
        return capture(args.suite, args.lock, argv[split + 1:])
    try:
        summary, differences = compare(args.base, args.other, args.expect_count)
    except (OSError, ValueError, UnicodeDecodeError) as error:
        print(f"full_output_uvm: {error}", file=sys.stderr)
        return 2
    for name, why in differences.items():
        print(f"{name}: {why}")
    print(f"{summary['base']} and {summary['other']}: {summary['tests']} tests with output, "
          f"{summary['without_output']} without output, {len(differences)} differences")
    return 1 if differences else 0


if __name__ == "__main__":
    sys.exit(main())
