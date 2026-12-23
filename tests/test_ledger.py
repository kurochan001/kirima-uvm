# Copyright (c) 2026 The kirima-uvm Authors
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

"""Offline checks for the ledger of creations, forks and random calls."""

import tempfile
import unittest
from pathlib import Path

from tools.ledger import ledger

SOURCE = """// x = new(); in a comment
class a extends b;
  function new(string name = "new");
    super.new(name);
  endfunction : new
  extern function void f();
  task t();
    process p = process::self();
    string s;
    c x;
    s = p.get_randstate();
    x = new("x");
    p.set_randstate(s);
    x = new;
    fork
      void'($urandom);
    join_none
    wait fork;
    q = new[4];
  endtask
endclass
function void a::f();
  void'(randomize());
endfunction
`define make(T) \\
  T y = new; \\
  fork join
"""


class LedgerTest(unittest.TestCase):
    def test_lists_sites_with_their_context(self):
        with tempfile.TemporaryDirectory() as directory:
            tree = Path(directory)
            (tree / "src").mkdir()
            (tree / "src/a.svh").write_text(SOURCE, encoding="utf-8")
            rows = [(r["line"], r["kind"], r["class"], r["routine"], r["restored"])
                    for r in ledger(tree)]
        self.assertEqual(rows, [
            (4, "super", "a", "new", ""),
            (11, "randstate", "a", "t", ""),
            (12, "new", "a", "t", "yes"),
            (13, "randstate", "a", "t", ""),
            (14, "new", "a", "t", ""),
            (15, "fork", "a", "t", ""),
            (16, "random", "a", "t", ""),
            (19, "array", "a", "t", ""),
            (23, "random", "a", "f", ""),
            (26, "new", "", "`make", ""),
            (27, "fork", "", "`make", ""),
        ])


if __name__ == "__main__":
    unittest.main()
