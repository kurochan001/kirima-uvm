// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0055 (PHASE-RTE-THREADS). In the task phase
// pre_reset, phase_started, phase_ready_to_end and phase_ended each spawn a
// thread that waits 4 ns and then records the time. phase_ready_to_end also
// raises an objection on the first call and drops it 2 ns later, so it is
// called twice. A thread spawned in the task of the phase itself must still
// end with the phase. In the function phase end_of_elaboration,
// phase_ready_to_end spawns one more thread. main_phase waits long enough
// and prints when each thread finished, or that it never did.

`include "uvm_macros.svh"

module phase_rte_threads_controls;
  import uvm_pkg::*;

  class t extends uvm_test;
    `uvm_component_utils(t)
    int started_at = -1, ready_at[$], ended_at = -1, task_at = -1, function_ready_at = -1;
    int ready_calls, function_ready_calls;
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
    function void phase_started(uvm_phase phase);
      if (phase.get_name() == "pre_reset")
        fork begin #4; started_at = int'($time); end join_none
    endfunction
    function void phase_ready_to_end(uvm_phase phase);
      if (phase.get_name() == "pre_reset") begin
        automatic int k = ready_calls++;
        ready_at.push_back(-1);
        fork begin #4; ready_at[k] = int'($time); end join_none
        if (k == 0) begin
          phase.raise_objection(this, "again");
          fork begin #2; phase.drop_objection(this, "again"); end join_none
        end
      end
      if (phase.get_name() == "end_of_elaboration") begin
        function_ready_calls++;
        fork begin #4; function_ready_at = int'($time); end join_none
      end
    endfunction
    function void phase_ended(uvm_phase phase);
      if (phase.get_name() == "pre_reset")
        fork begin #4; ended_at = int'($time); end join_none
    endfunction
    task pre_reset_phase(uvm_phase phase);
      phase.raise_objection(this);
      fork begin #10; task_at = int'($time); end join_none
      #1;
      phase.drop_objection(this);
    endtask
    function string at(int value);
      return (value < 0) ? "never" : $sformatf("at %0d", value);
    endfunction
    task main_phase(uvm_phase phase);
      phase.raise_objection(this);
      #20;
      $display("UT: pre_reset started thread %s", at(started_at));
      $display("UT: pre_reset ready_to_end calls %0d", ready_calls);
      foreach (ready_at[i]) $display("UT: pre_reset ready_to_end thread %0d %s", i, at(ready_at[i]));
      $display("UT: pre_reset ended thread %s", at(ended_at));
      $display("UT: pre_reset task thread %s", at(task_at));
      $display("UT: end_of_elaboration ready_to_end calls %0d thread %s", function_ready_calls,
               at(function_ready_at));
      phase.drop_objection(this);
    endtask
  endclass

  initial run_test("t");
endmodule
