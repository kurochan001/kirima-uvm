// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for GLOB-LITERAL. See glob-literal.md. In the fix mode the lines
// that start with UT: are the same with and without DPI. The lines that start
// with RE: hold regular expressions, which need DPI.
module automatic glob_literal_controls;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  task check(string expr, string strs[$]);
    string line = {"UT: ", expr, " :"};
    foreach (strs[i]) line = {line, $sformatf(" %s=%0d", strs[i], uvm_is_match(expr, strs[i]))};
    $display("%s", line);
  endtask

  initial begin
    int value;
    // The three special characters and plain text.
    check("top.env", '{"top.env", "topXenv", "top.env2", "xtop.env"});
    check("a*b", '{"ab", "aXYb", "aXYc"});
    check("a?b", '{"aXb", "ab"});
    check("a+b", '{"aXYb", "ab"});
    check("*", '{"x", "^$|{}\\"});
    // Characters that are special only in regular expressions.
    check("^top", '{"^top", "top"});
    check("top$", '{"top$", "top"});
    check("^top$", '{"^top$", "top"});
    check("^", '{"^", "x"});
    check("$", '{"$", "x"});
    check("^*", '{"^", "^ab", "ab"});
    check("*$", '{"$", "ab$", "ab"});
    check("a^b", '{"a^b", "ab"});
    check("a$b", '{"a$b", "ab"});
    check("a|b", '{"a|b", "a", "b", "ab"});
    check("a{2}", '{"a{2}", "aa"});
    check("a\\b", '{"a\\b", "ab"});
    check("a\\*", '{"a\\", "a\\bc", "a*"});
    check("\\bus[3] .x", '{"\\bus[3] .x", "bus3 .x"});
    check("a[0]", '{"a[0]", "a0"});
    check("(a)", '{"(a)", "a"});
    check("a/b", '{"a/b", "ab"});
    check("/", '{"x/"});
    // Twice, because the results are kept.
    check("^top", '{"^top", "top"});
    // Settings use the same expressions for their scopes.
    uvm_config_db #(int)::set(null, "^agent*", "f", 1);
    uvm_config_db #(int)::set(null, "agent$", "f", 2);
    value = 0; void'(uvm_config_db #(int)::get(null, "agent", "f", value)); $display("UT: scope agent %0d", value);
    value = 0; void'(uvm_config_db #(int)::get(null, "^agent1", "f", value)); $display("UT: scope ^agent1 %0d", value);
    value = 0; void'(uvm_config_db #(int)::get(null, "agent$", "f", value)); $display("UT: scope agent$ %0d", value);
`ifndef UVM_NO_DPI
    $display("RE: %0d %0d %0d %0d", uvm_is_match("/^a|b$/", "ab"), uvm_is_match("/a{2}/", "xaay"), uvm_is_match("/^a$/", "a"),
             uvm_is_match("/^a$/", "ab"));
    $display("RE: %s %s", uvm_glob_to_re("a.b*"), uvm_glob_to_re("^a$"));
`endif
    $finish;
  end
endmodule
