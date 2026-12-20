# Copyright (c) 2026 The kirima-uvm Authors
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

"""Match kirimasim failures to the suite's cause ledger and write CSV to stdout."""

import argparse
import csv
import json
import sys
from collections import defaultdict
from pathlib import Path


def route(entry):
    """Assign a single investigation. Ledger kind is independent of run symptoms."""
    test = entry["test"]
    ev = entry["evidence"]
    primary = ev["clauses"][0]
    if entry["cause"] == "interpretation":
        if primary == "B.6.3":
            return "PACK"
        if ev["basis"] == "ambiguity":
            return "READ"
        if ev["basis"] in ("printed", "printed-by-library"):
            return "TEXT"
        raise ValueError(f"{test}: unknown interpretation basis")
    if entry["cause"] != "library":
        raise ValueError(f"{test}: unknown ledger category")
    if ev.get("deviations"):
        return "DEVIATION"
    if test.startswith(("uG/test_command_arg_values_", "uF/test_is_match_plus_")):
        return "DPI"
    special = {
        "5.7.2.2": "FLAGS",
        "18.5.5.9": "MASK",
        "F.7.3.2": "ABORT",
        "18.2.4.16": "MAP",
        "18.8.3.1": "FIFO",
        "17.2.2.4": "ENDIAN",
        "14.4.4.1": "SEQ-API",
        "17.2.3.3.1": "HDL-API",
        "E.8.1": "VIRTUAL",
        "E.3.3": "EXCLUDE",
    }
    if primary in special:
        return special[primary]
    if entry["kind"] == "build":
        return "BUILD"
    if primary.startswith(("17.", "18.", "19.", "E.")):
        return "RAL"
    if primary.startswith(("14.", "15.")):
        return "SEQ"
    if primary.startswith(("16.", "B.")):
        return "RECORD"
    return "CORE"


def symptom(reason):
    if reason.startswith("output differs:"):
        return "output"
    if reason.startswith("output differs (exit 2)"):
        return "exit-2"
    if reason == "the design was accepted, but it is illegal":
        return "accepted-illegal"
    raise ValueError(f"unrecognized failure symptom: {reason!r}")


def rows(run, ledger):
    if run["simulator"] != "kirimasim" or run["runner_changed"]:
        raise ValueError("expected a kirimasim result from an unchanged runner")
    by_test = {e["test"]: e for e in ledger["causes"]}
    if len(by_test) != len(ledger["causes"]):
        raise ValueError("duplicate test in ledger")
    groups = defaultdict(list)
    for test, result in run["tests"].items():
        if result["status"] in ("pass", "unsupported"):
            continue
        if result["status"] != "fail":
            raise ValueError(f"{test}: unexpected status")
        entry = by_test.get(test)
        if not entry or entry["inputs_sha256"] != result["inputs_sha256"]:
            raise ValueError(f"{test}: missing ledger entry or changed test inputs")
        note = entry["note"]
        groups[entry["cause"], note["ja"], note["en"]].append(test)

    # Number the largest groups first within each category. IDs are snapshot-local.
    numbers = defaultdict(int)
    output = []
    for (cause, _, _), tests in sorted(
        groups.items(), key=lambda pair: (-len(pair[1]), min(pair[1]))
    ):
        numbers[cause] += 1
        group = f"{cause[0].upper()}{numbers[cause]:03d}"
        for test in tests:
            entry = by_test[test]
            ev = entry["evidence"]
            files = sorted({item["file"] for item in ev.get("library", [])})
            output.append((
                route(entry), group, test, cause, entry["kind"],
                symptom(run["tests"][test]["reason"]), ev.get("basis", ""),
                " ".join(ev["clauses"]), " ".join(files),
                entry["review"]["status"], entry["inputs_sha256"],
            ))
    return sorted(output)


def main():
    parser = argparse.ArgumentParser(
        description=__doc__, epilog="See docs/failures.md for the pinned inputs and procedure."
    )
    parser.add_argument("result", type=Path, help="JSON from run_kirimasim.py --json")
    parser.add_argument("ledger", type=Path, help="coverage/known_causes.json from the same suite revision")
    args = parser.parse_args()
    try:
        data = rows(json.loads(args.result.read_text(encoding="utf-8")),
                    json.loads(args.ledger.read_text(encoding="utf-8")))
    except (OSError, ValueError, KeyError) as error:
        parser.error(str(error))
    writer = csv.writer(sys.stdout, lineterminator="\n")
    writer.writerow(("task", "group", "test", "cause", "ledger_kind", "symptom",
                     "basis", "clauses", "source_files", "review", "inputs_sha256"))
    writer.writerows(data)


if __name__ == "__main__":
    main()
