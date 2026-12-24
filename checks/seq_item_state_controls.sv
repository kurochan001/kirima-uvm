// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patches 0065 (SEQ-DEPTH) and 0066 (ITEM-REPORT-FILTER).
// The controls print the depth of a sequence while its parent changes,
// after set_depth and after start_item; and they count, with a report
// catcher, the messages that reach the report handler when an item whose
// sequencer has the verbosity limit UVM_NONE calls uvm_report_* directly
// with UVM_HIGH and UVM_NONE, when the action of an id is UVM_NO_ACTION,
// and when the report macros are used.

`include "uvm_macros.svh"

module seq_item_state_controls;
  import uvm_pkg::*;

  int seen[uvm_severity];

  class catcher extends uvm_report_catcher;
    function new(string name = "catcher");
      super.new(name);
    endfunction
    virtual function action_e catch();
      if (get_id() inside {"PROBE", "QUIET"}) begin
        seen[get_severity()]++;
        return CAUGHT;
      end
      return THROW;
    endfunction
  endclass

  class packet extends uvm_sequence_item;
    `uvm_object_utils(packet)
    function new(string name = "packet");
      super.new(name);
    endfunction
  endclass

  class plain extends uvm_sequence #(packet);
    `uvm_object_utils(plain)
    function new(string name = "plain");
      super.new(name);
    endfunction
  endclass

  function automatic void show(string step);
    $display("UT: %s: info %0d warning %0d error %0d fatal %0d", step,
             seen[UVM_INFO], seen[UVM_WARNING], seen[UVM_ERROR], seen[UVM_FATAL]);
    seen.delete();
  endfunction

  class t extends uvm_test;
    `uvm_component_utils(t)
    uvm_sequencer #(packet) sqr;
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
    function void build_phase(uvm_phase phase);
      catcher c = new();
      uvm_report_cb::add(null, c);
      sqr = new("sqr", this);
    endfunction

    function void depth_cases();
      plain a = new("a");
      plain b = new("b");
      plain c = new("c");
      packet p = new("p");
      b.set_parent_sequence(a);
      c.set_parent_sequence(b);
      $display("UT: depth with parents a and b: %0d", c.get_depth());
      c.set_parent_sequence(a);
      $display("UT: depth after the parent becomes a: %0d", c.get_depth());
      c.set_parent_sequence(null);
      $display("UT: depth without a parent: %0d", c.get_depth());
      c.set_depth(7);
      c.set_parent_sequence(b);
      $display("UT: depth after set_depth(7) and a new parent: %0d", c.get_depth());
      p.set_item_context(b, sqr);
      p.set_parent_sequence(a);
      $display("UT: depth of an item after set_item_context and a new parent: %0d", p.get_depth());
    endfunction

    function void report_cases();
      packet p = new("p");
      p.set_sequencer(sqr);
      sqr.set_report_verbosity_level(UVM_NONE);
      p.uvm_report_info("PROBE", "m", UVM_HIGH);
      p.uvm_report_warning("PROBE", "m", UVM_HIGH);
      p.uvm_report_error("PROBE", "m", UVM_HIGH);
      p.uvm_report_fatal("PROBE", "m", UVM_HIGH);
      show("direct calls with UVM_HIGH");
      p.uvm_report_info("PROBE", "m", UVM_NONE);
      p.uvm_report_warning("PROBE", "m", UVM_NONE);
      p.uvm_report_error("PROBE", "m", UVM_NONE);
      p.uvm_report_fatal("PROBE", "m", UVM_NONE);
      show("direct calls with UVM_NONE");
      p.uvm_report_warning("PROBE", "m", UVM_HIGH, "", 0, "", 1);
      p.uvm_report_error("PROBE", "m", UVM_HIGH, "", 0, "", 1);
      show("direct calls with UVM_HIGH, already checked");
      sqr.set_report_id_action("QUIET", UVM_NO_ACTION);
      p.uvm_report_warning("QUIET", "m");
      p.uvm_report_error("QUIET", "m");
      show("direct calls for an id with UVM_NO_ACTION");
      `uvm_warning_context("PROBE", "m", p)
      `uvm_error_context("PROBE", "m", p)
      show("macros with UVM_NONE");
    endfunction

    task run_phase(uvm_phase phase);
      depth_cases();
      report_cases();
    endtask
  endclass

  initial run_test("t");
endmodule
