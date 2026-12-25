# Copyright (c) 2026 The kirima-uvm Authors
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

"""Offline checks for the strict comparison of whole outputs."""

import hashlib
import json
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

from tools.full_output_uvm import compare, main

# A suite with one runner whose tests print their name and the library.
SUITE = {
    "suite_results": """
from pathlib import Path
ROOT = Path(__file__).parent.parent
def find_tests(): return [ROOT / "tests" / n for n in ("u01/a.sv", "u01/b.sv", "u01/c.sv")]
def header(test): return {"should_fail_because": "x"} if test.stem == "c" else {}
def test_id(test): return str(test.relative_to(ROOT / "tests"))[:-3]
def fingerprints(tests): return {test_id(t): "a" * 64 for t in tests}
def runner_digest(simulator): return simulator
def tool_version(command): return "Verilator 5.054"
""",
    "run_with_uvm": """
import suite_results
def use_lock(path):
    suite_results.VERSION = path.stem
    return {"version": path.stem}
""",
    "run_verilator_cmdline": """
import subprocess, suite_results
SIMULATOR = "verilator_cmdline"
def selected(tests): return tests
def load_declarations(): return {"u01/a": {}}
def run(test, verilator, seed, build_jobs, *, seeds, declarations):
    if test.stem == "b": return False, f"seed {seed}: output differs: reason"
    for each in seeds:
        subprocess.run(["/tmp/Vt", test.stem, str(each), str(sorted(declarations))])
    return True, ""
""",
    "full_output": """
import suite_results
class Recorder:
    def __init__(self, module, is_run): self.is_run = is_run
    def __enter__(self):
        import run_verilator_cmdline as runner, types
        def run(command):
            assert self.is_run(command)
            self.runs.append((" ".join(command[1:]), None))
        runner.subprocess = types.SimpleNamespace(run=run)
        return self
    def __exit__(self, *_): pass
    def collect(self, call):
        self.runs = []
        return call(), self.runs
def normalize(text, simulator, *, cwd): return f"{simulator}: {text}"
def captured_inputs(tests, before, outputs): return {n: before[n] for n in outputs}
CAPTURES = []
def write_capture(*args): CAPTURES.append(args)
""",
}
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

    def test_builds_once_for_every_seed_on_verilator(self):
        tools = self.root / "suite/tools"
        tools.mkdir(parents=True)
        for name, text in SUITE.items():
            (tools / f"{name}.py").write_text(text, encoding="utf-8")
        def captures(*arguments):
            with mock.patch.dict(sys.modules), mock.patch.object(sys, "path", list(sys.path)):
                for name in SUITE:
                    sys.modules.pop(name, None)
                self.assertEqual(main(["capture-verilator", str(self.root / "suite"), "--runner",
                                       "cmdline", "--output", "out", *arguments]), 0)
                return sys.modules["full_output"].CAPTURES, sys.modules["suite_results"]
        written, results = captures("--lock", "1.0-c0.lock")
        self.assertEqual(results.VERSION, "1.0-c0")
        self.assertEqual(written, [(
            Path(f"out/seed-{seed}"), "verilator_cmdline", "Verilator 5.054", seed,
            "verilator_cmdline", {"u01/a": f"verilator: a {seed} ['u01/a']"},
            {"u01/a": "match", "u01/b": "output differs"}, {"u01/a": "a" * 64})
            for seed in (1, 73)])
        written, _ = captures("--every", "2", "--seeds", "5")
        self.assertEqual([(entry[3], entry[6]) for entry in written],
                         [(5, {"u01/b": "output differs"})])


if __name__ == "__main__":
    unittest.main()
