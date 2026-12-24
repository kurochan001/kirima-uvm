// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Patch 0124: get_domain of phases while schedules are put together, and the
// phase hooks of components in three domains. The output must be the same with
// the library before and after the patch.
module phase_domain_controls;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  class extra_phase extends uvm_task_phase;
    function new(string name);
      super.new(name);
    endfunction
    virtual task exec_task(uvm_component comp, uvm_phase phase);
      $display("UT: %0t %s runs %s", $time, comp.get_full_name(), phase.get_name());
      #3;
    endtask
  endclass

  function automatic string domain_of(uvm_phase phase);
    uvm_domain domain = phase.get_domain();
    return domain == null ? "none" : domain.get_name();
  endfunction

  class part extends uvm_component;
    `uvm_component_utils(part)
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
    function void log(string text, uvm_phase phase);
      $display("UT: %0t %s %s %s of %s", $time, get_full_name(), text, phase.get_name(),
               domain_of(phase));
    endfunction
    virtual function void phase_started(uvm_phase phase);
      log("starts", phase);
    endfunction
    virtual function void phase_ready_to_end(uvm_phase phase);
      log("is ready to end", phase);
    endfunction
    virtual function void phase_ended(uvm_phase phase);
      log("ends", phase);
    endfunction
    virtual task main_phase(uvm_phase phase);
      phase.raise_objection(this);
      #(get_name().getc(0) == "a" ? 5 : 8);
      phase.drop_objection(this);
    endtask
  endclass

  class test extends uvm_test;
    `uvm_component_utils(test)
    part a, b, c;
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
    virtual function void build_phase(uvm_phase phase);
      uvm_domain first = new("first"), second = new("second");
      a = part::type_id::create("a", this);
      b = part::type_id::create("b", this);
      c = part::type_id::create("c", b);
      uvm_domain::add_uvm_phases(first);
      uvm_domain::add_uvm_phases(second);
      uvm_domain::get_common_domain().add(first, .with_phase(uvm_run_phase::get()));
      uvm_domain::get_common_domain().add(second, .with_phase(uvm_run_phase::get()));
      a.set_domain(first);
      b.set_domain(second);
    endfunction
  endclass

  // The domain of each phase before and after every step.
  function automatic void build_by_hand();
    uvm_domain domain = new("by_hand"), other = new("other"), third = new("third");
    uvm_phase schedule = new("schedule", UVM_PHASE_SCHEDULE);
    uvm_phase inner = new("inner", UVM_PHASE_SCHEDULE);
    extra_phase one = new("one"), two = new("two");
    uvm_phase found;
    $display("UT: new: %s %s %s", domain_of(domain), domain_of(schedule), domain_of(one));
    schedule.add(one);
    found = schedule.find(one);
    $display("UT: in a schedule: %s", domain_of(found));
    inner.add(two);
    schedule.add(inner);
    found = inner.find(two);
    $display("UT: in an inner schedule: %s %s", domain_of(inner), domain_of(found));
    domain.add(schedule);
    $display("UT: in a domain: %s %s %s %s", domain_of(schedule), domain_of(inner),
             domain_of(found), domain_of(schedule.find(one)));
    other.add(two);
    $display("UT: also in another domain: %s %s", domain_of(other.find(two)), domain_of(found));
    // The schedule moves to a third domain, which changes the domain of its phases.
    third.add(schedule);
    $display("UT: moved: %s %s %s %s", domain_of(schedule), domain_of(inner), domain_of(found),
             domain_of(domain));
  endfunction

  initial begin
    build_by_hand();
    run_test("test");
  end
endmodule
