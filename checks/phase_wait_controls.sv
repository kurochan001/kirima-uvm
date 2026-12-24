// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0051 (PHASE-WAIT). A phase starts in
// UVM_PHASE_UNINITIALIZED, and the controls move it to UVM_PHASE_DORMANT and
// then to UVM_PHASE_EXECUTING with set_state. Waiters for single states and
// for a mask of states start first. For each waiter the controls print the
// step at which it returned: at the start, after DORMANT, after EXECUTING,
// or never.

`include "uvm_macros.svh"

module phase_wait_controls;
  import uvm_pkg::*;

  int step;
  int returned[7];
  string labels[7] = '{"eq uninitialized", "ne uninitialized", "eq dormant",
                       "ne dormant", "eq started or executing",
                       "ne started or executing", "lte uninitialized"};
  string steps[4] = '{"at the start", "after dormant", "after executing", "never"};

  initial begin
    automatic uvm_phase p = new("p", UVM_PHASE_IMP);
    automatic uvm_phase_state mask = uvm_phase_state'(UVM_PHASE_STARTED | UVM_PHASE_EXECUTING);
    uvm_phase_state states[7];
    uvm_wait_op ops[7];

    states = '{UVM_PHASE_UNINITIALIZED, UVM_PHASE_UNINITIALIZED, UVM_PHASE_DORMANT,
               UVM_PHASE_DORMANT, mask, mask, UVM_PHASE_UNINITIALIZED};
    ops = '{UVM_EQ, UVM_NE, UVM_EQ, UVM_NE, UVM_EQ, UVM_NE, UVM_LTE};
    foreach (returned[i]) returned[i] = 3;
    for (int i = 0; i < 7; i++) begin
      automatic int k = i;
      fork
        begin
          p.wait_for_state(states[k], ops[k]);
          returned[k] = step;
        end
      join_none
    end
    #1;
    step = 1;
    p.set_state(UVM_PHASE_DORMANT);
    #1;
    step = 2;
    p.set_state(UVM_PHASE_EXECUTING);
    #1;
    foreach (labels[i]) $display("UT: %s returned %s", labels[i], steps[returned[i]]);
    $finish;
  end
endmodule
