// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0049 (ROOT-GUARD). A child component reports an error,
// in build_phase by default, or in end_of_elaboration_phase when built with
// -DROOT_GUARD_IN_EOE. The controls print when the end_of_elaboration_phase
// of the child and the test run, when the root reports its BUILDERR fatal,
// and whether start_of_simulation_phase runs.

`include "uvm_macros.svh"

module root_guard_controls;
  import uvm_pkg::*;

  int eoe_seen;

  class child extends uvm_component;
    `uvm_component_utils(child)
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
    function void build_phase(uvm_phase phase);
`ifndef ROOT_GUARD_IN_EOE
      `uvm_error("CHILD", "error in build_phase")
`endif
    endfunction
    function void end_of_elaboration_phase(uvm_phase phase);
      eoe_seen++;
      $display("UT: child end_of_elaboration_phase errors %0d",
               uvm_report_server::get_server().get_severity_count(UVM_ERROR));
`ifdef ROOT_GUARD_IN_EOE
      `uvm_error("CHILD", "error in end_of_elaboration_phase")
`endif
    endfunction
    function void start_of_simulation_phase(uvm_phase phase);
      $display("UT: child start_of_simulation_phase");
    endfunction
  endclass

  class trial extends uvm_test;
    `uvm_component_utils(trial)
    child c;
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
    function void build_phase(uvm_phase phase);
      c = child::type_id::create("c", this);
    endfunction
    function void end_of_elaboration_phase(uvm_phase phase);
      eoe_seen++;
      $display("UT: test end_of_elaboration_phase");
    endfunction
    function void report_phase(uvm_phase phase);
      $display("UT: test report_phase");
    endfunction
  endclass

  class catcher extends uvm_report_catcher;
    function new(string name = "catcher");
      super.new(name);
    endfunction
    virtual function action_e catch();
      if (get_severity() == UVM_FATAL)
        $display("UT: fatal %s after %0d end_of_elaboration_phase calls, errors %0d", get_id(),
                 eoe_seen, uvm_report_server::get_server().get_severity_count(UVM_ERROR));
      return THROW;
    endfunction
  endclass

  initial begin
    automatic catcher c = new();
    uvm_report_cb::add(null, c);
    run_test("trial");
  end
endmodule
