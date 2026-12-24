# Copyright (c) 2026 The kirima-uvm Authors
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

"""Offline checks for the strict comparison of whole outputs."""

import hashlib
import json
import tempfile
import unittest
from pathlib import Path
from unittest import mock

from tools.full_output_uvm import compare, main

OUTPUT = "UVM_INFO <root>/third_party/uvm/{uvm}/src/base/x.svh(12) [ID] text\nUT: ok\n"


class FullOutputUvmTest(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name)
        self.a = self.capture("a", "1.0")
        self.b = self.capture("b", "1.0-c0")

    def capture(self, name, uvm, outputs=None, **changes):
        directory = self.root / name
        (directory / "u01").mkdir(parents=True)
        outputs = outputs or {"u01/t1": OUTPUT.format(uvm=uvm), "u01/t2": "UT: two\n"}
        tests = {}
        for test, text in outputs.items():
            (directory / (test + ".txt")).write_bytes(text.encode("utf-8"))
            tests[test] = {"sha256": hashlib.sha256(text.encode("utf-8")).hexdigest(),
                           "lines": text.count("\n"), "status": "pass",
                           "inputs_sha256": "a" * 64, "inputs_changed": False}
        index = {"kind": "full-output-capture", "simulator": "kirimasim", "version": "0.7.0",
                 "seed": None, "runner_sha256": "c" * 64, "uvm": uvm, "tests": tests,
                 "without_output": ["u01/t3"],
                 "configuration": {"binary_sha256": "d" * 64, "uvm": uvm,
                                   "uvm_content_sha256": uvm * 8}}
        for key, value in changes.items():
            index[key] = value
        (directory / "index.json").write_text(json.dumps(index), encoding="utf-8")
        return directory

    def edit(self, directory, update):
        path = directory / "index.json"
        index = json.loads(path.read_text(encoding="utf-8"))
        update(index)
        path.write_text(json.dumps(index), encoding="utf-8")

    def test_library_paths_alone_do_not_differ(self):
        summary, differences = compare(self.a, self.b)
        self.assertEqual((summary["tests"], differences), (2, {}))
        self.assertEqual(main(["compare", str(self.a), str(self.b)]), 0)

    def test_reports_output_status_and_test_differences(self):
        moved = OUTPUT.format(uvm="1.0-c0").replace("(12)", "(13)")
        other = self.capture("c", "1.0-c0", {"u01/t1": moved, "u01/t4": "UT: four\n"})
        self.edit(other, lambda index: index["tests"]["u01/t1"].update(status="fail"))
        _, differences = compare(self.a, other)
        self.assertEqual(differences, {"u01/t1": "status pass became fail",
                                       "u01/t2": "missing in other",
                                       "u01/t4": "missing in base"})
        self.edit(other, lambda index: index["tests"]["u01/t1"].update(status="pass"))
        _, differences = compare(self.a, other)
        self.assertTrue(differences["u01/t1"].startswith("line 1: "))
        self.assertEqual(main(["compare", str(self.a), str(other)]), 1)

    def test_rejects_changed_outputs_inputs_and_lists(self):
        (self.b / "u01/t2.txt").write_text("UT: edited\n", encoding="utf-8")
        with self.assertRaisesRegex(ValueError, "does not match the capture index"):
            compare(self.a, self.b)
        self.b = self.capture("c", "1.0-c0", without_output=[])
        self.edit(self.b, lambda index: index["tests"]["u01/t2"].update(inputs_changed=True))
        _, differences = compare(self.a, self.b)
        self.assertEqual(differences, {"(tests without output)": "the lists differ",
                                       "u01/t2": "inputs differ or are unverified"})

    def test_refuses_a_gap_common_to_both_captures(self):
        # Each capture holds two tests with output and lists one without.
        self.assertEqual(main(["compare", str(self.a), str(self.b), "--expect-count", "3"]), 0)
        self.assertEqual(main(["compare", str(self.a), str(self.b), "--expect-count", "4"]), 2)
        for directory in (self.a, self.b):
            self.edit(directory, lambda index: index.update(tests={}))
        with self.assertRaisesRegex(ValueError, "0 with output"):
            compare(self.a, self.b)

    def test_refuses_captures_that_differ_beyond_the_library(self):
        for key, value in (("version", "0.8.0"), ("seed", 5), ("runner_sha256", "e" * 64)):
            with self.subTest(key=key):
                other = self.capture(key, "1.0-c0", **{key: value})
                with self.assertRaisesRegex(ValueError, f"differ in {key}"):
                    compare(self.a, other)
        self.edit(self.b, lambda index: index["configuration"].update(binary_sha256="f" * 64))
        with self.assertRaisesRegex(ValueError, "configurations differ in binary_sha256"):
            compare(self.a, self.b)
        self.assertEqual(main(["compare", str(self.a), str(self.b)]), 2)

    def test_passes_the_arguments_after_the_separator_to_the_capture(self):
        with mock.patch("tools.full_output_uvm.capture", return_value=0) as capture:
            self.assertEqual(main(["capture", "suite", "--lock", "b.lock", "--",
                                   "--simulator", "kirimasim", "--output", "out"]), 0)
            main(["capture", "suite", "--", "--lock", "x"])
        self.assertEqual(capture.call_args_list, [
            mock.call(Path("suite"), Path("b.lock"), ["--simulator", "kirimasim", "--output", "out"]),
            mock.call(Path("suite"), None, ["--lock", "x"])])


if __name__ == "__main__":
    unittest.main()
