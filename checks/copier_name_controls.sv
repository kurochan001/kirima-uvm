// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0020 (COPIER-NAME). Built without a define, the controls
// construct a copier without a name, which is unnamed in the fix mode. Built
// with -DCOPIER_NAME_OFFICIAL, they pass "" as the name. Both should print the
// same lines.

`include "uvm_macros.svh"

module copier_name_controls;
  import uvm_pkg::*;

  class item extends uvm_object;
    int value;
    `uvm_object_utils_begin(item)
      `uvm_field_int(value, UVM_DEFAULT)
    `uvm_object_utils_end
    function new(string name = "item");
      super.new(name);
    endfunction
  endclass

  initial begin
`ifdef COPIER_NAME_OFFICIAL
    automatic uvm_copier c = new("");
`else
    automatic uvm_copier c = new();
`endif
    automatic item a = new("a"), b = new("b");

    a.value = 5;
    b.copy(a, c);
    $display("UT: copier [%s] %s, copied %0d", c.get_name(), c.get_type_name(), b.value);
    $display("UT: default copier [%s]", uvm_copier::get_default().get_name());
  end
endmodule
