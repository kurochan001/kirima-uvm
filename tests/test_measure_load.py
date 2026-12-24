# Copyright (c) 2026 The kirima-uvm Authors
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

"""Offline checks for the load measurement with a stand-in simulator."""

import contextlib
import io
import json
import re
import sys
import tempfile
import unittest
from pathlib import Path

from tools.measure_load import BENCH, LOADS, conditions, main, split_counters

# Costs 1000 instructions to start and 7 for each operation, or 5 with "fast".
SIMULATOR = '''#!{python}
import json, sys
if "--version" in sys.argv:
    print("stand-in 1")
    sys.exit()
plus = dict(a[1:].split("=", 1) for a in sys.argv if a.startswith("+") and "=" in a)
source = next(a for a in sys.argv if a.endswith("uvm_pkg.sv"))
n = int(plus["N"])
print("stand-in: info: args: " + " ".join(sys.argv[1:]))
print(f"UVM_INFO {{source}}(1) @ 0: hello")
print(f"LOAD {{plus['LOAD']}} n={{n}} m={{plus['M']}} time=0 sum={{'1' if 'other' in source else '0'}}")
print("UVM_ERROR :    %d" % ("broken" in source))
print("UVM_FATAL :    0")
print(json.dumps({{"vm.instrs": 1000 + (5 if "fast" in source else 7) * n}}))
'''


class MeasureLoadTest(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name)
        self.simulator = self.root / "simulator"
        self.simulator.write_text(SIMULATOR.format(python=sys.executable), encoding="utf-8")
        self.simulator.chmod(0o755)

    def measure(self, *libraries, load="item"):
        for name in libraries:
            (self.root / name / "src").mkdir(parents=True, exist_ok=True)
        record = self.root / "out.json"
        output, errors = io.StringIO(), io.StringIO()
        with contextlib.redirect_stdout(output), contextlib.redirect_stderr(errors):
            status = main([*(str(self.root / name) for name in libraries), "--runs", "2",
                           "--kirimasim", str(self.simulator), "--load", load,
                           "--json", str(record)])
        data = json.loads(record.read_text(encoding="utf-8")) if record.exists() else None
        return status, output.getvalue(), errors.getvalue(), data

    def test_gives_the_instructions_of_one_operation(self):
        status, table, _, data = self.measure("uvm", "uvm-fast")
        self.assertEqual(status, 0)
        self.assertEqual([row["size"] for row in data["summary"]], [1, 16])
        for row in data["summary"]:
            self.assertEqual({k: v["instructions"] for k, v in row["libraries"].items()},
                             {"uvm": 7, "uvm-fast": 5})
        self.assertIn("| 1.40 |", table)
        self.assertEqual(len(data["samples"]["uvm"][0]["runs"]), 2)

    def test_reports_a_library_with_another_output(self):
        status, _, errors, data = self.measure("uvm", "uvm-other")
        self.assertEqual(status, 1)
        self.assertEqual(len(data["output_differs"]), 4)
        self.assertIn("the output of uvm-other", errors)

    def test_stops_at_a_uvm_error(self):
        status, _, errors, data = self.measure("broken")
        self.assertEqual((status, data), (2, None))
        self.assertIn("UVM_ERROR is not 0", errors)

    def test_splits_only_a_counter_line(self):
        self.assertEqual(split_counters('a\n{"vm.instrs": 3}\n'), ("a\n", 3))
        self.assertEqual(split_counters("a\nb\n"), ("a\nb\n", None))

    def test_every_load_is_in_the_bench(self):
        cases = re.findall(r'^ +((?:"\w+"(?:, )?)+):(?: |$)', BENCH.read_text(encoding="utf-8"), re.MULTILINE)
        names = {name for case in cases for name in re.findall(r'"(\w+)"', case)}
        self.assertEqual(LOADS.keys(), names)
        self.assertEqual(len(conditions(["env"])), 2)


if __name__ == "__main__":
    unittest.main()
