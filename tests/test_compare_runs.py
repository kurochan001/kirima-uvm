# Copyright (c) 2026 The kirima-uvm Authors
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

"""Offline checks for the comparison of two runs."""

import copy
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

from tools.compare_runs import compare

ROOT = Path(__file__).resolve().parents[1]


class CompareRunsTest(unittest.TestCase):
    def setUp(self):
        self.a = {
            "simulator": "kirimasim", "version": "kirimasim 0.7.0",
            "runner_sha256": "c" * 64, "runner_changed": False,
            "configuration": {"uvm": "2020.3.2", "uvm_content_sha256": "a" * 64,
                              "binary_sha256": "d" * 64, "timeout_seconds": 900},
            "tests": {
                "u05/control": {"status": "pass", "inputs_sha256": "1" * 64},
                "u05/target": {"status": "fail", "inputs_sha256": "2" * 64,
                               "reason": "output differs: line 1"},
                "u18/skipped": {"status": "unsupported", "inputs_sha256": "3" * 64,
                                "reason": "no DPI"},
            },
        }
        self.b = copy.deepcopy(self.a)
        self.b["configuration"].update(uvm="2020.3.2-b1", uvm_content_sha256="b" * 64)

    def change(self, test, status, reason=""):
        self.b["tests"][test].update(status=status, reason=reason)
        return {k: [t for t, *_ in v] for k, v in compare(self.a, self.b).items() if k != "same"}

    def test_names_each_change(self):
        self.assertEqual(self.change("u05/target", "fail", "output differs: line 1"), {})
        for status, reason, name in (
            ("pass", "", "fixed"),
            ("fail", "output differs: line 1 is missing", "different reason"),
            ("unsupported", "a class property", "fail to unsupported"),
            ("fail", "output differs (exit 3): internal error", "new abnormal exit"),
            ("fail", "crashed (signal 11)", "new abnormal exit"),
            ("fail", "timed out", "new abnormal exit"),
        ):
            with self.subTest(reason=reason):
                self.assertEqual(self.change("u05/target", status, reason), {name: ["u05/target"]})

    def test_lost_matches_include_unsupported(self):
        for status in ("fail", "unsupported"):
            with self.subTest(status=status):
                self.assertEqual(self.change("u05/control", status, "new"),
                                 {"lost match": ["u05/control"]})

    def test_ignores_only_the_library_directory_in_reasons(self):
        self.a["tests"]["u05/target"]["reason"] = "third_party/uvm/2020.3.2/src/a.svh: null"
        self.assertEqual(
            self.change("u05/target", "fail", "third_party/uvm/2020.3.2-b1/src/a.svh: null"), {})
        self.assertEqual(
            self.change("u05/target", "fail", "third_party/uvm/2020.3.2-b1/src/b.svh: null"),
            {"different reason": ["u05/target"]})

    def test_rejects_runs_that_cannot_be_compared(self):
        def remove_test(run): del run["tests"]["u05/control"]
        def change_input(run): run["tests"]["u05/control"]["inputs_sha256"] = "9" * 64
        def change_binary(run): run["configuration"]["binary_sha256"] = "9" * 64
        def add_seed(run): run["configuration"]["seed"] = 1
        def change_runner(run): run["runner_changed"] = True
        for change, message in ((remove_test, "only one run"), (change_input, "input fingerprints"),
                                (change_binary, "binary_sha256"), (add_seed, "seed"),
                                (change_runner, "unchanged runner")):
            with self.subTest(message=message):
                b = copy.deepcopy(self.b)
                change(b)
                with self.assertRaisesRegex(ValueError, message):
                    compare(self.a, b)

    def run_cli(self, *options):
        with tempfile.TemporaryDirectory() as directory:
            paths = [Path(directory) / name for name in ("a.json", "b.json")]
            for path, run in zip(paths, (self.a, self.b)):
                path.write_text(json.dumps(run), encoding="utf-8")
            return subprocess.run([sys.executable, ROOT / "tools/compare_runs.py", *paths, *options],
                                  capture_output=True, text=True)

    def test_exit_codes(self):
        self.assertEqual(self.run_cli("--identical").returncode, 0)
        self.change("u05/target", "pass")
        self.assertEqual(self.run_cli().returncode, 0)
        result = self.run_cli("--identical")
        self.assertEqual(result.returncode, 1)
        self.assertIn("fixed: 1\n  u05/target", result.stdout)
        self.change("u05/control", "fail", "new")
        self.assertEqual(self.run_cli().returncode, 1)
        self.b["version"] = "other"
        self.assertEqual(self.run_cli().returncode, 2)
