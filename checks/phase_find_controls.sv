// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0050 (PHASE-FIND). The controls build a schedule with
// the build and connect phases and look phases up through the schedule,
// through its build node and through the run node of the common domain. For
// each lookup they print whether the result is the node, the implementation
// or null, and its phase type.

`include "uvm_macros.svh"

module phase_find_controls;
  import uvm_pkg::*;

  function automatic string what(uvm_phase got, uvm_phase node, uvm_phase imp);
    if (got == null) return "null";
    if (got == node) return {"node ", got.get_phase_type().name()};
    if (got == imp) return {"imp ", got.get_phase_type().name()};
    return {"other ", got.get_phase_type().name()};
  endfunction

  initial begin
    automatic uvm_phase sched = new("sched", UVM_PHASE_SCHEDULE);
    automatic uvm_phase build_imp = uvm_build_phase::get();
    automatic uvm_phase connect_imp = uvm_connect_phase::get();
    automatic uvm_phase run_imp = uvm_run_phase::get();
    uvm_phase build_node, connect_node, run_node;

    sched.add(build_imp);
    sched.add(connect_imp);
    build_node = sched.find(build_imp);
    connect_node = sched.find(connect_imp);
    run_node = uvm_domain::get_common_domain().find(run_imp);

    $display("UT: schedule build %s", what(sched.find(build_imp), build_node, build_imp));
    $display("UT: build node own imp %s", what(build_node.find(build_imp), build_node, build_imp));
    $display("UT: build node itself %s", what(build_node.find(build_node), build_node, build_imp));
    $display("UT: build node connect %s", what(build_node.find(connect_imp), connect_node, connect_imp));
    $display("UT: connect node build %s", what(connect_node.find(build_imp), build_node, build_imp));
    $display("UT: build node run %s", what(build_node.find(run_imp), run_node, run_imp));
    $display("UT: common run %s", what(uvm_domain::get_common_domain().find(run_imp), run_node, run_imp));
    $display("UT: run node own imp %s", what(run_node.find(run_imp), run_node, run_imp));
  end
endmodule
