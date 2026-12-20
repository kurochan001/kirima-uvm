# Copyright (c) 2026 The kirima-uvm Authors
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

"""Offline checks for the index generator and the published baseline."""

import csv
import json
import subprocess
import sys
import tempfile
import unittest
from collections import Counter, defaultdict
from pathlib import Path

from tools.failure_index import rows

ROOT = Path(__file__).resolve().parents[1]
INDEX = ROOT / "docs/failures.csv"


class FailureIndexTest(unittest.TestCase):
    def setUp(self):
        self.entry = {
            "test": "u05/test_pair",
            "cause": "library",
            "kind": "runtime",
            "inputs_sha256": "a" * 64,
            "note": {"ja": "組み合わせ", "en": "pair"},
            "review": {"status": "ai"},
            "evidence": {"clauses": ["5.7.2.2"]},
        }
        self.ledger = {"causes": [self.entry]}
        self.failure = {
            "status": "fail", "inputs_sha256": "a" * 64, "reason": "output differs: example"
        }
        self.run_data = {
            "simulator": "kirimasim",
            "runner_changed": False,
            "tests": {
                "u05/test_pair": self.failure,
                "u05/test_control": {"status": "pass"},
                "u05/test_skipped": {"status": "unsupported"},
            },
        }

    def test_cli_indexes_only_failures_and_matches_csv_format(self):
        with tempfile.TemporaryDirectory() as directory:
            result = Path(directory) / "result.json"
            ledger = Path(directory) / "ledger.json"
            result.write_text(json.dumps(self.run_data), encoding="utf-8")
            ledger.write_text(json.dumps(self.ledger), encoding="utf-8")
            output = subprocess.check_output(
                [sys.executable, ROOT / "tools/failure_index.py", result, ledger], text=True
            )
        header, row = output.splitlines()
        self.assertEqual(header, INDEX.read_text(encoding="utf-8").splitlines()[0])
        self.assertEqual(row, "FLAGS,L001,u05/test_pair,library,runtime,output,,5.7.2.2,,ai," + "a" * 64)

    def test_grouping_uses_both_languages_and_is_independent_of_run_order(self):
        for name, ja in (("a", "別の説明"), ("z", "組み合わせ")):
            self.ledger["causes"].append(dict(self.entry, test=name, note={"ja": ja, "en": "pair"}))
            self.run_data["tests"][name] = self.failure
        result = rows(self.run_data, self.ledger)
        self.assertEqual([(r[1], r[2]) for r in result],
                         [("L001", "u05/test_pair"), ("L001", "z"), ("L002", "a")])
        self.run_data["tests"] = dict(reversed(self.run_data["tests"].items()))
        self.assertEqual(rows(self.run_data, self.ledger), result)

    def test_reject_changed_inputs_or_runner(self):
        self.failure["inputs_sha256"] = "b" * 64
        with self.assertRaisesRegex(ValueError, "changed test inputs"):
            rows(self.run_data, self.ledger)
        self.run_data["runner_changed"] = True
        with self.assertRaisesRegex(ValueError, "unchanged runner"):
            rows(self.run_data, self.ledger)

    def test_reject_duplicate_or_missing_ledger_entries(self):
        with self.assertRaisesRegex(ValueError, "duplicate test"):
            rows(self.run_data, {"causes": [self.entry, self.entry]})
        with self.assertRaisesRegex(ValueError, "missing ledger entry"):
            rows(self.run_data, {"causes": []})


class BaselineTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        with INDEX.open(encoding="utf-8", newline="") as stream:
            cls.cases = list(csv.DictReader(stream))

    def test_snapshot(self):
        self.assertEqual(len(self.cases), 381)
        self.assertEqual(len({r["test"] for r in self.cases}), 381)
        self.assertEqual(len({r["group"] for r in self.cases}), 207)
        self.assertEqual(Counter(r["cause"] for r in self.cases),
                         {"library": 314, "interpretation": 67})
        self.assertEqual(Counter(r["symptom"] for r in self.cases),
                         {"output": 278, "exit-2": 102, "accepted-illegal": 1})
        for case in self.cases:
            self.assertRegex(case["inputs_sha256"], r"^[0-9a-f]{64}$", case["test"])

    def test_work_list_counts(self):
        counts = Counter(r["task"] for r in self.cases)
        groups = defaultdict(set)
        for case in self.cases:
            groups[case["task"]].add(case["group"])
        expected = {task: (n, len(groups[task])) for task, n in counts.items()}
        for name in ("TODO.md", "TODO.ja.md"):
            with self.subTest(name=name):
                listed = {}
                for line in (ROOT / name).read_text(encoding="utf-8").splitlines():
                    if line.startswith(("| P", "| R ")):
                        _, priority, task, cases, notes, *_ = line.split("|")
                        if priority.strip() in {"P0", "P1", "P2", "R"}:
                            listed[task.strip().strip("`")] = (int(cases), int(notes))
                self.assertEqual(listed, expected)
