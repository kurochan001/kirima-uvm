# Copyright (c) 2026 The kirima-uvm Authors
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
import contextlib
import io
import stat
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import compare_source

# Prints the files, as a preprocessor without macros would, and the path of
# the library, as `__FILE__ does.
FAKE = f"""#!{sys.executable}
import sys
files = [a for a in sys.argv[1:] if not a.startswith(("-", "+"))]
for f in files:
    text = open(f).read()
    if "FAIL" in text: sys.exit("no such include")
    if "ONLY_DPI" in text and "-DUVM_NO_DPI" in sys.argv: text = text.replace("ONLY_DPI", "")
    print('"' + f + '"' if f.endswith("uvm_pkg.sv") else "", text)
"""


class CompareSource(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.dir = Path(tmp.name)
        self.tool = self.dir / "fake"
        self.tool.write_text(FAKE)
        self.tool.chmod(self.tool.stat().st_mode | stat.S_IXUSR)

    def library(self, name, text):
        src = self.dir / name / "src"
        src.mkdir(parents=True)
        (src / "uvm_pkg.sv").write_text(text)
        return str(src.parent)

    def run_main(self, *args):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            status = compare_source.main([*args, "--verilator", str(self.tool)])
        return status, out.getvalue()

    def test_tokens(self):
        self.assertEqual(compare_source.tokens('a  = {"x  \\" y",b1};'), ["a", "=", "{", '"x  \\" y"', ",", "b1", "}", ";"])

    def test_first_difference(self):
        self.assertIsNone(compare_source.first_difference(["a"], ["a"]))
        self.assertEqual(compare_source.first_difference(["a", "b"], ["a", "c"]), 1)
        self.assertEqual(compare_source.first_difference(["a"], ["a", "b"]), 1)

    def test_white_space_and_paths_do_not_count(self):
        a, b = self.library("a", "if (x)  y;"), self.library("b", "if(x)\n  y;")
        status, out = self.run_main(a, b)
        self.assertEqual(status, 0)
        self.assertEqual(out.count("the same"), len(compare_source.DEFINES))

    def test_a_string_counts_with_its_spaces(self):
        a, b = self.library("a", '"x y"'), self.library("b", '"x  y"')
        self.assertEqual(self.run_main(a, b)[0], 1)

    def test_a_difference_in_one_set_of_defines(self):
        a, b = self.library("a", "x ONLY_DPI ;"), self.library("b", "x ;")
        status, out = self.run_main(a, b)
        self.assertEqual(status, 1)
        self.assertIn("UVM_NO_DPI: the same", out)
        self.assertIn("with DPI: token", out)

    def test_testbenches_count(self):
        a = self.library("a", "x ;")
        bench = self.dir / "bench.sv"
        bench.write_text("module m; endmodule")
        status, out = self.run_main(a, a, str(bench))
        self.assertEqual(status, 0)
        self.assertIn("the same 7 tokens", out)

    def test_an_error_of_the_preprocessor_is_not_equality(self):
        a = self.library("a", "FAIL")
        with self.assertRaisesRegex(RuntimeError, "no such include"):
            self.run_main(a, a)


if __name__ == "__main__":
    unittest.main()
