// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patches 0060 (RESPONSE-REPORT-DEFAULT) and 0061
// (RESPONSE-DEPTH-CHECK). A report catcher counts and catches the error
// messages. A sequence that is not started receives its responses through
// put_response, and the controls print its settings, the errors and the
// number of queued responses after each step: overflowing a queue of depth
// 1 with the default report setting and after disabling the reports, and
// setting the depth below, equal to and above the number of queued
// responses, to -1, and to 0 on an empty queue.

`include "uvm_macros.svh"

module response_queue_controls;
  import uvm_pkg::*;

  int errors;

  class catcher extends uvm_report_catcher;
    function new(string name = "catcher");
      super.new(name);
    endfunction
    virtual function action_e catch();
      if (get_severity() == UVM_ERROR) begin
        errors++;
        return CAUGHT;
      end
      return THROW;
    endfunction
  endclass

  class item extends uvm_sequence_item;
    `uvm_object_utils(item)
    function new(string name = "item");
      super.new(name);
    endfunction
  endclass

  class probe extends uvm_sequence #(item);
    `uvm_object_utils(probe)
    function new(string name = "probe");
      super.new(name);
    endfunction
    function int queued();
      return response_queue.size();
    endfunction
    function void respond(int n);
      repeat (n) begin
        item r = new("r");
        put_response(r);
      end
    endfunction
  endclass

  function automatic void show(string step, probe p);
    $display("UT: %s: reports %0d depth %0d errors %0d queued %0d", step,
             p.get_response_queue_error_report_enabled(),
             p.get_response_queue_depth(), errors, p.queued());
    errors = 0;
  endfunction

  initial begin
    catcher c;
    probe p;
    c = new();
    uvm_report_cb::add(null, c);

    p = new("a");
    show("new sequence", p);
    p.set_response_queue_depth(1);
    p.respond(2);
    show("two responses at depth 1", p);

    p = new("b");
    p.set_response_queue_error_report_enabled(0);
    p.set_response_queue_depth(1);
    p.respond(2);
    show("the same with reports disabled", p);

    p = new("c");
    p.respond(3);
    show("three responses at depth 8", p);
    p.set_response_queue_depth(2);
    show("depth 2", p);
    p.set_response_queue_depth(3);
    show("depth 3", p);
    p.set_response_queue_depth(4);
    show("depth 4", p);
    p.set_response_queue_depth(-1);
    show("depth -1", p);
    p.clear_response_queue();
    p.set_response_queue_depth(0);
    show("depth 0 after clearing", p);
  end
endmodule
