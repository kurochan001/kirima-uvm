// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Two schedules of one domain contain the same phases. Prints the schedule of
// the node that find and find_by_name return from different starting points.

module phase_schedule_controls;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  class one_phase extends uvm_topdown_phase;
    function new(string name);
      super.new(name);
    endfunction
    virtual function void exec_func(uvm_component comp, uvm_phase phase);
    endfunction
  endclass

  function automatic string where(uvm_phase node);
    uvm_phase owner;
    if (node == null) return "none";
    owner = node.get_parent();
    if (owner == null) return {node.get_name(), " without a parent"};
    return {owner.get_name(), ".", node.get_name()};
  endfunction

  function automatic void look(string from, uvm_phase start, uvm_phase phase);
    $display("UT: from %s, %s: find %s, by name %s, whole graph %s", from, phase.get_name(),
             where(start.find(phase)), where(start.find_by_name(phase.get_name())),
             where(start.find(phase, 0)));
  endfunction

  initial begin
    automatic uvm_domain domain = new("domain");
    automatic uvm_phase first = new("first", UVM_PHASE_SCHEDULE);
    automatic uvm_phase second = new("second", UVM_PHASE_SCHEDULE);
    automatic uvm_phase inner = new("inner", UVM_PHASE_SCHEDULE);
    automatic one_phase a = new("a");
    automatic one_phase b = new("b");
    automatic one_phase c = new("c");
    automatic one_phase d = new("d");
    automatic one_phase late = new("late");
    automatic one_phase missing = new("missing");
    uvm_phase first_b, second_a, second_b, second_c, inner_a;

    // first: a, b, c.  second: a, b, the schedule inner with a and d, c.
    first.add(a);
    first.add(b);
    first.add(c);
    inner.add(a);
    inner.add(d);
    second.add(a);
    second.add(b);
    look("second alone", second, a);
    second_a = second.find(a);
    second_b = second.find(b);
    second.add(inner);
    second.add(c);
    second_c = second.find(c);
    inner_a = inner.find(a);
    first_b = first.find(b);
    domain.add(first);
    domain.add(second);

    look("first", first, a);
    look("first", first, c);
    look("first", first, d);
    look("second", second, a);
    look("second", second, b);
    look("second", second, c);
    look("second", second, d);
    look("second", second, missing);
    look("inner", inner, a);
    look("inner", inner, b);
    look("inner", inner, c);
    look("first.b", first_b, a);
    look("first.b", first_b, b);
    look("first.b", first_b, c);
    look("second.a", second_a, a);
    look("second.a", second_a, c);
    look("second.b", second_b, a);
    look("second.b", second_b, c);
    look("second.c", second_c, a);
    look("inner.a", inner_a, b);
    look("inner.a", inner_a, c);
    look("domain", domain, a);
    look("domain", domain, c);

    // The place of a new phase is given by a phase that both schedules have.
    second.add(late, .after_phase(a), .before_phase(b));
    $display("UT: late: %s, after second.a %0d, before second.b %0d, after first.b %0d",
             where(second.find(late)), second_a.is_before(second.find(late)),
             second_b.is_after(second.find(late)), first_b.is_before(second.find(late)));

    // The phases of the library.
    domain = uvm_domain::get_common_domain();
    look("common", domain, uvm_run_phase::get());
    look("common run", domain.find(uvm_run_phase::get()), uvm_build_phase::get());
    look("common run", domain.find(uvm_run_phase::get()), uvm_report_phase::get());
    domain = uvm_domain::get_uvm_domain();
    look("uvm", domain, uvm_reset_phase::get());
    look("uvm reset", domain.find(uvm_reset_phase::get()), uvm_shutdown_phase::get());
    look("uvm main", domain.find(uvm_main_phase::get()), uvm_reset_phase::get());
    $finish;
  end
endmodule
