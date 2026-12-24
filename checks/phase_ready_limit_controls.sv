// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0048 (PHASE-READY-LIMIT). The controls change the
// default limit of ready_to_end iterations through the core service and then
// through uvm_phase. After each change they print the value of the core
// service, the default of uvm_phase, the limit of the main node of the UVM
// schedule, which the first call of uvm_coreservice_t::get creates, and the
// limits of a new phase and of a phase with its own limit. A test then raises
// an objection in each phase_ready_to_end of the main phase, and prints how
// many times that was called with a default of 4.

`include "uvm_macros.svh"

module phase_ready_limit_controls;
  timeunit 1ns; timeprecision 1ps;
  import uvm_pkg::*;

  class trial extends uvm_test;
    `uvm_component_utils(trial)
    int ready_calls;
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
    task main_phase(uvm_phase phase);
      phase.raise_objection(this);
      #1ns;
      phase.drop_objection(this);
    endtask
    virtual function void phase_ready_to_end(uvm_phase phase);
      if (phase.get_name() == "main") begin
        ready_calls++;
        phase.raise_objection(this);
        fork
          begin
            #1ns;
            phase.drop_objection(this);
          end
        join_none
      end
    endfunction
    virtual function void report_phase(uvm_phase phase);
      $display("UT: run main ready_to_end calls %0d", ready_calls);
    endfunction
  endclass

  uvm_phase own;

  function automatic void show(string when);
    uvm_coreservice_t cs = uvm_coreservice_t::get();
    uvm_phase node = uvm_domain::get_uvm_domain().find(uvm_main_phase::get());
    uvm_phase fresh = new("fresh", UVM_PHASE_NODE);
    $display("UT: %s core %0d default %0d main_node %0d new %0d own %0d", when,
             cs.get_phase_max_ready_to_end(), uvm_phase::get_default_max_ready_to_end_iterations(),
             node.get_max_ready_to_end_iterations(), fresh.get_max_ready_to_end_iterations(),
             own.get_max_ready_to_end_iterations());
  endfunction

  initial begin
    automatic uvm_coreservice_t cs = uvm_coreservice_t::get();
    own = new("own", UVM_PHASE_NODE);
    own.set_max_ready_to_end_iterations(2);
    show("initial");
    cs.set_phase_max_ready_to_end(5);
    show("core_set_5");
    uvm_phase::set_default_max_ready_to_end_iterations(8);
    show("phase_set_8");
    cs.set_phase_max_ready_to_end(4);
    uvm_phase::set_default_max_ready_to_end_iterations(4);
    show("both_set_4");
    run_test("trial");
  end

  initial begin
    #100ns;
    $fatal(1, "watchdog");
  end
endmodule
