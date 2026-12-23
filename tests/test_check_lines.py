# Copyright (c) 2026 The kirima-uvm Authors
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

"""Offline checks for the line check of patched libraries."""

import shutil
import tempfile
import unittest
from pathlib import Path

from tools.check_lines import check, location_macros

MACROS = """`define uvm_line `__LINE__
`define uvm_info(ID, MSG) \\
  report(ID, MSG, `uvm_line)
`define plain(X) X
"""
BODY = """class c;
  // comment

  function void f();
    `uvm_info("ID", "text")
    `plain(1);
  endfunction
endclass
"""


class CheckLinesTest(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.official = Path(directory.name) / "official"
        (self.official / "src/macros").mkdir(parents=True)
        (self.official / "src/macros/m.svh").write_text(MACROS, encoding="utf-8")
        (self.official / "src/c.svh").write_text(BODY, encoding="utf-8")
        self.patched = Path(directory.name) / "patched"
        shutil.copytree(self.official, self.patched)

    def edit(self, old, new):
        path = self.patched / "src/c.svh"
        text = path.read_text(encoding="utf-8")
        self.assertEqual(text.count(old), 1)
        path.write_text(text.replace(old, new), encoding="utf-8")

    def test_finds_macros_that_expand_to_a_location_at_any_depth(self):
        self.assertEqual(location_macros(self.official),
                         {"__FILE__", "__LINE__", "uvm_line", "uvm_info"})

    def test_accepts_an_identical_tree_and_replaced_lines(self):
        self.assertEqual(check(self.official, self.patched), [])
        self.edit("\n\n", '\n`include "kirima/x.svh"\n')
        self.edit("// comment", "// Modified by Kirima UVM")
        self.edit("`plain(1);", "`plain(2);")
        (self.patched / "src/kirima").mkdir()
        (self.patched / "src/kirima/x.svh").write_text("`define x\n", encoding="utf-8")
        self.assertEqual(check(self.official, self.patched), [])

    def test_rejects_a_moved_or_changed_message_and_a_missing_file(self):
        self.edit("// comment", "// one\n// two")
        self.assertEqual(check(self.official, self.patched), ["src/c.svh: 8 lines became 9"])
        self.edit("// one\n// two", "// comment")
        self.edit('"text"', '"other"')
        self.assertEqual(check(self.official, self.patched), ["src/c.svh:5: a message line changed"])
        self.edit('"other"', '"text"')
        self.edit("\n\n", "\n`uvm_info(\"NEW\", \"x\")\n")
        self.assertEqual(check(self.official, self.patched), ["src/c.svh:3: a message line changed"])
        (self.patched / "src/c.svh").unlink()
        self.assertEqual(check(self.official, self.patched), ["src/c.svh: missing in the patched tree"])


if __name__ == "__main__":
    unittest.main()
