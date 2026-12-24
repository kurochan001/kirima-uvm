// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0052 (OBJECTION-TOTALS). The test builds the
// hierarchy test, a, b and c, and makes two objections, one in propagation
// mode 0 and one in mode 1. It raises and drops the same objections on both:
// two on c, then one on b, then drops those of c and of b. After each step it
// prints the totals of c, b, a, the test and the root for both objections.
// It also prints the hooks that a, which is never a source, received, and
// when a waiter for a total of 3 on a returned. It then raises the same
// objections again but drops those of b before those of c, and prints how
// many times all_dropped ran for b.

`include "uvm_macros.svh"

module objection_totals_controls;
  import uvm_pkg::*;

  uvm_objection o0, o1;

  class node extends uvm_component;
    int hooks0, hooks1, all0, all1;
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
    function void raised(uvm_objection objection, uvm_object source_obj, string description,
                         int count);
      if (objection == o0) hooks0++;
      if (objection == o1) hooks1++;
    endfunction
    function void dropped(uvm_objection objection, uvm_object source_obj, string description,
                          int count);
      if (objection == o0) hooks0++;
      if (objection == o1) hooks1++;
    endfunction
    task all_dropped(uvm_objection objection, uvm_object source_obj, string description,
                     int count);
      if (objection == o0) all0++;
      if (objection == o1) all1++;
    endtask
  endclass

  class t extends uvm_test;
    `uvm_component_utils(t)
    node a, b, c;
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
    function void build_phase(uvm_phase phase);
      a = new("a", this);
      b = new("b", a);
      c = new("c", b);
      o0 = new("o0");
      o1 = new("o1");
      o0.set_propagate_mode(0);
    endfunction
    function string totals(uvm_objection o);
      return $sformatf("%0d/%0d/%0d/%0d/%0d", o.get_objection_total(c), o.get_objection_total(b),
                       o.get_objection_total(a), o.get_objection_total(this),
                       o.get_objection_total(uvm_root::get()));
    endfunction
    function void show(string step);
      $display("UT: %s mode 0 %s mode 1 %s", step, totals(o0), totals(o1));
    endfunction
    task run_phase(uvm_phase phase);
      int waited = -1;
      phase.raise_objection(this);
      fork
        begin
          o0.wait_for_total_count(a, 3);
          waited = int'($time);
        end
      join_none
      #1;
      o0.raise_objection(c, "c", 2);
      o1.raise_objection(c, "c", 2);
      show("raise 2 on c");
      #1;
      o0.raise_objection(b, "b", 1);
      o1.raise_objection(b, "b", 1);
      show("raise 1 on b");
      #1;
      o0.drop_objection(c, "c", 2);
      o1.drop_objection(c, "c", 2);
      #1;
      show("drop 2 on c");
      o0.drop_objection(b, "b", 1);
      o1.drop_objection(b, "b", 1);
      #1;
      show("drop 1 on b");
      $display("UT: hooks of a mode 0 %0d mode 1 %0d", a.hooks0, a.hooks1);
      if (waited < 0) $display("UT: wait for 3 on a in mode 0 never returned");
      else $display("UT: wait for 3 on a in mode 0 returned at %0d", waited);
      b.all0 = 0;
      b.all1 = 0;
      o0.raise_objection(c, "c", 2);
      o1.raise_objection(c, "c", 2);
      o0.raise_objection(b, "b", 1);
      o1.raise_objection(b, "b", 1);
      o0.drop_objection(b, "b", 1);
      o1.drop_objection(b, "b", 1);
      #1;
      show("drop b first");
      o0.drop_objection(c, "c", 2);
      o1.drop_objection(c, "c", 2);
      #1;
      show("then drop c");
      $display("UT: all_dropped of b mode 0 %0d mode 1 %0d", b.all0, b.all1);
      phase.drop_objection(this);
    endtask
  endclass

  initial run_test("t");
endmodule
