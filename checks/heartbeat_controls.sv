// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0033 (HEARTBEAT). Part one restarts a heartbeat with a
// null event, once after stop and once while it runs, and counts the ILHBVNT
// errors. Part two tracks actor_a and actor_b in UVM_ONE_ACTIVE mode and lets
// only actor_a and an untracked outsider raise and drop the objection in
// each window, then switches to UVM_ALL_ACTIVE and lets both tracked actors
// do so. A report catcher counts the HBFAIL reports and demotes them, so the
// controls run to the end. The official release stops with a null access at
// the restart while running; define SKIP_RUNNING_RESTART to see part two.
`include "uvm_macros.svh"
module heartbeat_controls;
  import uvm_pkg::*;
  class participant extends uvm_component;
    function new(string name, uvm_component parent); super.new(name, parent); endfunction
  endclass
  class counter extends uvm_report_catcher;
    int hbfail, ilhbvnt, others;
    function new(); super.new("counter"); endfunction
    virtual function action_e catch();
      if (get_id() == "HBFAIL") hbfail++;
      else if (get_id() == "ILHBVNT") ilhbvnt++;
      else if (get_severity() != UVM_INFO) begin
        others++;
        $display("UT: other_report %s %s", get_severity().name(), get_id());
      end
      if (get_severity() != UVM_INFO) set_severity(UVM_INFO);
      return CAUGHT;
    endfunction
  endclass
  class t extends uvm_test;
    `uvm_component_utils(t)
    participant actor_a, actor_b, outsider;
    uvm_heartbeat restart, watch;
    uvm_objection sync, other;
    uvm_event#(uvm_object) tick, event_one;
    counter c;
    function new(string name, uvm_component parent); super.new(name, parent); endfunction
    function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      actor_a = new("actor_a", this); actor_b = new("actor_b", this);
      outsider = new("outsider", this);
      sync = new("sync"); other = new("other");
      tick = new("tick"); event_one = new("event_one");
      restart = new("restart", this, other);
      watch = new("watch", this, sync);
      c = new();
      uvm_report_cb::add(null, c);
    endfunction
    function void participate(uvm_component actor);
      sync.raise_objection(actor);
      sync.drop_objection(actor);
    endfunction
    task run_phase(uvm_phase phase);
      uvm_component actors[$];
      uvm_heartbeat_modes ignored;
      phase.raise_objection(this);
      ignored = restart.set_mode(UVM_ANY_ACTIVE);
      restart.start(event_one); #1;
      restart.stop(); #1;
      restart.start(); #1;
      $display("UT: restart_after_stop ilhbvnt %0d", c.ilhbvnt);
`ifndef SKIP_RUNNING_RESTART
      restart.start(); #1;
      $display("UT: restart_while_running ilhbvnt %0d", c.ilhbvnt);
`endif
      restart.stop();
      actors.push_back(actor_a); actors.push_back(actor_b);
      ignored = watch.set_mode(UVM_ONE_ACTIVE);
      watch.set_heartbeat(tick, actors);
      #1 tick.trigger();
      for (int i = 0; i < 2; i++) begin
        #1 participate(actor_a); participate(outsider);
        #1 tick.trigger();
        #1 $display("UT: one_active window %0d hbfail %0d", i, c.hbfail);
      end
      ignored = watch.set_mode(UVM_ALL_ACTIVE);
      for (int i = 0; i < 2; i++) begin
        #1 participate(actor_a); participate(actor_b);
        #1 tick.trigger();
        #1 $display("UT: all_active window %0d hbfail %0d", i, c.hbfail);
      end
      watch.stop();
      $display("UT: other_reports %0d", c.others);
      phase.drop_objection(this);
    endtask
  endclass
  initial run_test("t");
endmodule
