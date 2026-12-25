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

        # Writes the stand-in simulator as the model of a library.
        self.verilator = self.root / "verilator"
        self.verilator.write_text(f"""#!{sys.executable}
import os, pathlib, sys
if "--version" in sys.argv:
    print("stand-in 2")
    sys.exit()
if "broken" in os.getcwd():
    sys.exit("%Error: no build")
model = pathlib.Path(sys.argv[sys.argv.index("--Mdir") + 1])
model.mkdir()
code = pathlib.Path({str(self.simulator)!r}).read_text()
code = code.replace("import json, sys", f"import json, sys; sys.argv.append({{os.getcwd() + '/src/uvm_pkg.sv'!r}})")
code = "\\n".join(line for line in code.splitlines() if "vm.instrs" not in line)
(model / "Vuvm_load").write_text(code)
(model / "Vuvm_load").chmod(0o755)
""", encoding="utf-8")
        self.verilator.chmod(0o755)

    def measure(self, *libraries, load="item", options=()):
        for name in libraries:
            (self.root / name / "src").mkdir(parents=True, exist_ok=True)
        record = self.root / "out.json"
        output, errors = io.StringIO(), io.StringIO()
        with contextlib.redirect_stdout(output), contextlib.redirect_stderr(errors):
            status = main([*(str(self.root / name) for name in libraries), "--runs", "2",
                           *(options or ("--kirimasim", str(self.simulator))), "--load", load,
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

    def test_compares_libraries_on_several_simulators(self):
        other = self.root / "newer"
        other.write_text(self.simulator.read_text().replace("1000 +", "500 + n +"), encoding="utf-8")
        other.chmod(0o755)
        options = ("--kirimasim", str(self.simulator), "--kirimasim", f"new={other}")
        status, _, errors, data = self.measure("uvm", "uvm-fast", options=options)
        self.assertEqual(status, 0, errors)
        self.assertEqual({k: v["instructions"] for k, v in data["summary"][0]["libraries"].items()},
                         {"uvm on simulator": 7, "uvm-fast on simulator": 5,
                          "uvm on new": 8, "uvm-fast on new": 6})
        self.assertEqual(list(data["simulators"]), ["simulator", "new"])

    def test_stops_at_a_uvm_error(self):
        status, _, errors, data = self.measure("broken")
        self.assertEqual((status, data), (2, None))
        self.assertIn("UVM_ERROR is not 0", errors)

    def test_builds_with_verilator_and_scales_the_counts(self):
        options = ("--verilator", str(self.verilator), "--scale", "10")
        status, table, errors, data = self.measure("uvm", "uvm-fast", options=options)
        self.assertEqual(status, 0, errors)
        self.assertEqual({run["n"] for run in data["samples"]["uvm"]}, {1000, 40000})
        self.assertEqual({v["instructions"] for row in data["summary"]
                          for v in row["libraries"].values()}, {None})
        self.assertIn("| – |", table)
        self.assertEqual(self.measure("uvm", "uvm-other", options=options)[0], 1)
        status, _, errors, _ = self.measure("uvm", "broken", options=options)
        self.assertEqual(status, 2)
        self.assertIn("the build of broken failed", errors)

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
