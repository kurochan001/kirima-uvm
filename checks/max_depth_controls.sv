// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0023 (MAX-DEPTH). The controls print a chain of three
// objects with several maximum depths, which nests one level at a time, and
// then print the chain after pushing two active objects, which puts the depth
// above a maximum of 1. Built without a define, the second part needs the
// fix mode. Built with -DMAX_DEPTH_OFFICIAL, it sets the recursion policy to
// UVM_REFERENCE for that print instead. Both should print the same lines.

`include "uvm_macros.svh"

module max_depth_controls;
  import uvm_pkg::*;

  class leaf extends uvm_object;
    int v = 3;
    `uvm_object_utils_begin(leaf)
      `uvm_field_int(v, UVM_DEFAULT | UVM_DEC)
    `uvm_object_utils_end
    function new(string name = "leaf");
      super.new(name);
    endfunction
  endclass

  class mid extends uvm_object;
    int v = 2;
    leaf l;
    `uvm_object_utils_begin(mid)
      `uvm_field_int(v, UVM_DEFAULT | UVM_DEC)
      `uvm_field_object(l, UVM_DEFAULT)
    `uvm_object_utils_end
    function new(string name = "mid");
      super.new(name);
      l = new("l");
    endfunction
  endclass

  class outer extends uvm_object;
    int v = 1;
    mid m;
    `uvm_object_utils_begin(outer)
      `uvm_field_int(v, UVM_DEFAULT | UVM_DEC)
      `uvm_field_object(m, UVM_DEFAULT)
    `uvm_object_utils_end
    function new(string name = "outer");
      super.new(name);
      m = new("m");
    endfunction
  endclass

  initial begin
    automatic outer o = new("o");
    automatic leaf caller1 = new("caller1"), caller2 = new("caller2");
    automatic uvm_line_printer p = new("p");
    automatic int limits[] = '{-1, 0, 1, 2, 3};

    p.set_id_enabled(0);
    foreach (limits[i]) begin
      p.set_max_depth(limits[i]);
      $display("UT: max %0d %s", limits[i], o.sprint(p));
    end

    p.flush();
    p.set_max_depth(1);
    p.push_active_object(caller1);
    p.push_active_object(caller2);
`ifdef MAX_DEPTH_OFFICIAL
    p.set_recursion_policy(UVM_REFERENCE);
`endif
    p.print_object("o", o);
`ifdef MAX_DEPTH_OFFICIAL
    p.set_recursion_policy(UVM_DEFAULT_POLICY);
`endif
    $display("UT: above depth %0d %s", p.get_active_object_depth(), p.emit());
    void'(p.pop_active_object());
    void'(p.pop_active_object());
    p.flush();
    p.set_max_depth(3);
    p.push_active_object(caller1);
    p.push_active_object(caller2);
    p.print_object("o", o);
    $display("UT: below depth %0d %s", p.get_active_object_depth(), p.emit());
  end
endmodule
