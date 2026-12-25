# Copyright (c) 2026 The kirima-uvm Authors
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

"""Offline checks for the measurement of the DCCM testbench with stand-ins."""

import contextlib
import io
import json
import sys
import tempfile
import unittest
from pathlib import Path

from tools.measure_dccm import main, summarize, whole_run_ratio

# Costs 1000 instructions to start and 7 for each loop, or 5 with "fast".
SIMULATOR = '''#!{python}
import json, os, sys
where = " ".join(sys.argv) + os.getcwd()
loops = int(next(a for a in sys.argv if a.startswith("+LOOPS=")).split("=")[1])
print(f"{{loops}} loops", "other" in where)
print("DCCM TEST FAILED!!" if "broken" in where else "DCCM TEST PASSED!!")
if "--stats=json" in sys.argv:
    print(json.dumps({{"vm.instrs": 1000 + (5 if "fast" in where else 7) * loops}}))
'''
# Writes the stand-in simulator as the model.
VERILATOR = '''#!{python}
import pathlib, sys
model = pathlib.Path(sys.argv[sys.argv.index("--Mdir") + 1])
model.mkdir()
(model / "Vtbench_top").write_text(pathlib.Path({simulator!r}).read_text())
(model / "Vtbench_top").chmod(0o755)
'''


class MeasureDccmTest(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name)
        self.simulator, self.verilator = self.root / "simulator", self.root / "verilator"
        self.simulator.write_text(SIMULATOR.format(python=sys.executable), encoding="utf-8")
        self.verilator.write_text(VERILATOR.format(python=sys.executable, simulator=str(self.simulator)),
                                  encoding="utf-8")
        self.simulator.chmod(0o755)
        self.verilator.chmod(0o755)

    def measure(self, *libraries, verilator=False):
        for name in libraries:
            (self.root / name / "src").mkdir(parents=True, exist_ok=True)
        record = self.root / "out.json"
        simulator = ("--verilator", self.verilator) if verilator else ("--kirimasim", self.simulator)
        output, errors = io.StringIO(), io.StringIO()
        with contextlib.redirect_stdout(output), contextlib.redirect_stderr(errors):
            status = main([*(str(self.root / name) for name in libraries), "--veer", str(self.root),
                           "--snapshot", str(self.root), *map(str, simulator), "--runs", "2",
                           "--loops", "10", "20", "--json", str(record)])
        data = json.loads(record.read_text(encoding="utf-8")) if record.exists() else None
        return status, output.getvalue(), errors.getvalue(), data

    def test_separates_the_start_from_the_loops(self):
        status, table, _, data = self.measure("uvm", "uvm-fast")
        self.assertEqual(status, 0)
        rows = data["summary"]
        self.assertEqual([rows[name]["loop_instructions"] for name in rows], [7, 5])
        self.assertEqual([rows[name]["start_instructions"] for name in rows], [1000, 1000])
        self.assertIn("| uvm-fast | – | 1,000 |", table)

    def test_builds_once_with_verilator(self):
        status, _, _, data = self.measure("uvm", "uvm-fast", verilator=True)
        self.assertEqual(status, 0)
        self.assertIsNone(data["summary"]["uvm"]["loop_instructions"])
        self.assertGreater(data["summary"]["uvm"]["build_seconds"], 0)

    def test_reports_another_output_and_a_failed_test(self):
        self.assertEqual(self.measure("uvm", "uvm-other")[0], 1)
        status, _, errors, _ = self.measure("broken")
        self.assertEqual(status, 2)
        self.assertIn("the test did not pass", errors)

    def test_compares_the_runs_of_one_repetition(self):
        def runs(*times):
            return {1: [], 2: [{"seconds": time} for time in times]}
        # The machine is slower in the second repetition, for both libraries.
        self.assertEqual(whole_run_ratio(runs(2.0, 6.0, 2.2), runs(1.0, 4.0, 2.0), (1, 2), "seconds"),
                         [1.5, 1.1, 2.0])
        status, table, _, data = self.measure("uvm", "uvm-fast")
        self.assertEqual((status, data["summary"]["uvm"]["total_ratio"]), (0, [1, 1, 1]))
        self.assertIn("| 1.00 (1.00–1.00) |", table)

    def test_rejects_changing_instruction_counts(self):
        def sample(count):
            return {"instructions": count, "seconds": 1.0, "peak_bytes": 1}
        with self.assertRaises(ValueError):
            summarize({1: [sample(3), sample(4)], 2: [sample(5), sample(5)]}, (1, 2), "seconds")


if __name__ == "__main__":
    unittest.main()
