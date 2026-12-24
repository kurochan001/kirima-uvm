// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for PRINTED-NAMES. Each line starting with "UT:" is one
// observation. The official release rejects this file.

`include "uvm_macros.svh"

module printed_names_controls;
  import uvm_pkg::*;

  class counter extends uvm_report_catcher;
    int seen;
    function new(string name = "counter"); super.new(name); endfunction
    virtual function action_e catch();
      if (get_id() == "NAMES") begin seen++; return CAUGHT; end
      return THROW;
    endfunction
  endclass

  class test extends uvm_test;
    `uvm_component_utils(test)
    uvm_sequencer#(uvm_sequence_item) sequencer;
    function new(string name, uvm_component parent); super.new(name, parent); endfunction
    virtual function void build_phase(uvm_phase phase);
      uvm_sequencer_base base;
      counter c = new("c");
      sequencer = new("sequencer", this);
      base = sequencer;
      $display("UT: recording at first: %0d and %0d", base.is_auto_enabled_recording_enabled(),
               base.is_auto_item_recording_enabled());
      sequencer.disable_auto_item_recording();
      $display("UT: recording turned off: %0d and %0d", base.is_auto_enabled_recording_enabled(),
               base.is_auto_item_recording_enabled());
      uvm_report_db::add(null, c);
      `uvm_info("NAMES", "caught by the callback that uvm_report_db added", UVM_NONE)
      uvm_report_cb::delete(null, c);
      `uvm_info("NAMES", "not caught after uvm_report_cb deleted it", UVM_NONE)
      $display("UT: callback added and deleted by the two names: seen %0d", c.seen);
    endfunction
  endclass

  initial run_test("test");
endmodule
