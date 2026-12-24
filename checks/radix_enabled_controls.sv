// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0019 (RADIX-ENABLED). The controls print integral values
// with and without radix strings. Built without a define they turn the
// strings off with set_radix_enabled(0), which needs the fix mode. Built with
// -DRADIX_ENABLED_OFFICIAL they set each radix string to "" instead and set
// them back afterwards. Both should print the same lines.

`include "uvm_macros.svh"

module radix_enabled_controls;
  import uvm_pkg::*;

  class values extends uvm_object;
    `uvm_object_utils(values)
    function new(string name = "values");
      super.new(name);
    endfunction
    virtual function void do_print(uvm_printer printer);
      printer.print_field_int("hex", 42, 8, UVM_HEX);
      printer.print_field_int("bin", 5, 4, UVM_BIN);
      printer.print_field_int("dec", 42, 8, UVM_DEC);
      printer.print_field("wide", 72'h12_3456_789a_bcde_f012, 72, UVM_HEX);
      printer.print_field_int("default", 42, 8);
    endfunction
  endclass

  function automatic void set_prefixes(uvm_printer p, bit enabled);
`ifdef RADIX_ENABLED_OFFICIAL
    p.set_radix_string(UVM_HEX, enabled ? "'h" : "");
    p.set_radix_string(UVM_BIN, enabled ? "'b" : "");
    p.set_radix_string(UVM_DEC, enabled ? "'d" : "");
`else
    p.set_radix_enabled(enabled);
`endif
  endfunction

  initial begin
    automatic uvm_line_printer p = new("p");
    automatic values v = new("v");

    p.set_id_enabled(0);
    $display("UT: default %s", v.sprint(p));
    set_prefixes(p, 0);
    $display("UT: off %s", v.sprint(p));
    set_prefixes(p, 1);
    $display("UT: on %s", v.sprint(p));
  end
endmodule
