# Copyright (c) 2026 The kirima-uvm Authors
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

"""Write a testbench that compares uvm_re_match of two libraries without DPI.

    python3 checks/glob_match.py BEFORE_SRC AFTER_SRC NEW_FILE

The function for simulators without DPI is cut out of src/dpi/uvm_regex.svh of
both libraries and put into one package each. The testbench needs the include
directory AFTER_SRC. It compares the results of

- every expression of up to +EXPR=N characters of a, b, *, ?, ^, + and / with
  every string of up to +TEXT=N characters of a, b, * and ^, and
- +RANDOM=N long expressions with strings that match them or nearly do.

With the macro GLOB_MATCH_LIBRARY it also calls uvm_re_match of the uvm_pkg
that it is compiled with, which shows that the functions were cut out right.
+PART=I and +PARTS=N select a part of the expressions for parallel runs. With
KIRIMA_UVM_FIX_GLOB_PLUS both functions use the notation of the fix; BEFORE_SRC
then needs the patch 0095 too.
"""

import re
import sys
from pathlib import Path


def matcher(src):
    """The function that is compiled without DPI."""
    text = (src / "dpi/uvm_regex.svh").read_text(encoding="utf-8")
    found = re.findall(r"^function int uvm_re_match\(.*?^endfunction[^\n]*\n", text,
                       re.MULTILINE | re.DOTALL)
    # The first two are the versions with DPI, with and without the cache.
    if len(found) != 3 or "compexec" in found[2]:
        raise SystemExit(f"{src}: uvm_re_match without DPI not found")
    return found[2]


def testbench(before, after):
    return f"""// Written by checks/glob_match.py.
`include "kirima/fix_glob_plus.svh"
package glob_before;
{matcher(before)}endpackage
package glob_after;
`include "kirima/glob_prepare.svh"
{matcher(after)}endpackage

module glob_match;
  string expr_letters = "ab*?^+/";
  string text_letters = "ab*^";
  int max_expr, max_text, randoms, part, parts;
  longint pairs, hits, differences;

  // The word number n of the length over the letters.
  function automatic string word(string letters, int length, int n);
    word = "";
    repeat (length) begin
      word = {{word, letters.substr(n % letters.len(), n % letters.len())}};
      n /= letters.len();
    end
  endfunction

  function automatic void compare(string re, string str);
    int b = glob_before::uvm_re_match(re, str);
    int a = glob_after::uvm_re_match(re, str);
`ifdef GLOB_MATCH_LIBRARY
    if (uvm_pkg::uvm_re_match(re, str) != b) differences++;
`endif
    pairs++;
    if (b == 0) hits++;
    if (a != b) begin
      differences++;
      if (differences <= 5) $display("DIFF: '%s' '%s' before %0d after %0d", re, str, b, a);
    end
  endfunction

  // A long expression and a string that fits it, sometimes with one change.
  function automatic void long_pair();
    string names = "abcdefgh_.0123456789[]";
    string re = "", str = "";
    int length = $urandom_range(60, 1);
    if ($urandom_range(9) == 0) re = "^";
    repeat (length) begin
      int k = $urandom_range(names.len() - 1);
      string c = names.substr(k, k);
      case ($urandom_range(19))
        0: begin re = {{re, "*"}}; repeat ($urandom_range(5)) str = {{str, c}}; end
        1: begin re = {{re, "?"}}; str = {{str, c}}; end
        2: begin re = {{re, "+"}}; repeat ($urandom_range(3)) str = {{str, "+"}}; end
        default: begin re = {{re, c}}; str = {{str, c}}; end
      endcase
    end
    case ($urandom_range(5))
      0: if (str.len() > 0) str.putc($urandom_range(str.len() - 1), "x");
      1: if (str.len() > 1) str = str.substr(0, $urandom_range(str.len() - 2));
      2: str = {{str, "x"}};
      3: if (re.len() > 1) re = re.substr(0, $urandom_range(re.len() - 2));
      default: ;
    endcase
    compare(re, str);
    compare(re, re);
  endfunction

  initial begin
    if (!$value$plusargs("EXPR=%d", max_expr)) max_expr = 3;
    if (!$value$plusargs("TEXT=%d", max_text)) max_text = 3;
    if (!$value$plusargs("RANDOM=%d", randoms)) randoms = 20000;
    if (!$value$plusargs("PART=%d", part)) part = 0;
    if (!$value$plusargs("PARTS=%d", parts)) parts = 1;
    for (int i = 0; i <= max_expr; i++)
      for (int n = part; n < expr_letters.len() ** i; n += parts) begin
        automatic string re = word(expr_letters, i, n);
        for (int j = 0; j <= max_text; j++)
          for (int m = 0; m < text_letters.len() ** j; m++)
            compare(re, word(text_letters, j, m));
      end
    $display("UT: short pairs %0d matches %0d differences %0d", pairs, hits, differences);
    pairs = 0; hits = 0;
    repeat (randoms) long_pair();
    $display("UT: long pairs %0d matches %0d differences %0d", pairs, hits, differences);
    $finish;
  end
endmodule
"""


def main():
    if len(sys.argv) != 4:
        raise SystemExit(__doc__)
    out = Path(sys.argv[3])
    if out.exists():
        raise SystemExit(f"{out} exists")
    out.write_text(testbench(Path(sys.argv[1]), Path(sys.argv[2])), encoding="utf-8")


if __name__ == "__main__":
    main()
