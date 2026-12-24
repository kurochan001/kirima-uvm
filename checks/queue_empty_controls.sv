// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0029 (QUEUE-EMPTY). The controls pop the front and the
// back of empty uvm_queue objects of four-state, two-state, string, enum and
// class types, and of a queue after it was emptied. For each pop they print
// whether the value is that of a nonexistent array entry and how many QUEUEPOP
// warnings a catcher counted. A pop from a queue that is not empty comes
// last and should give its value without a warning.
`include "uvm_macros.svh"
module queue_empty_controls;
  import uvm_pkg::*;
  typedef enum logic [1:0] {RED = 1, BLUE = 2} color_t;
  class pop_catcher extends uvm_report_catcher;
    int warnings;
    function new();
      super.new("pop_catcher");
    endfunction
    virtual function action_e catch();
      if (get_id() == "QUEUEPOP" && get_severity() == UVM_WARNING) begin
        warnings++;
        $display("UT: warning %s", get_message());
        return CAUGHT;
      end
      return THROW;
    endfunction
  endclass
  initial begin
    automatic pop_catcher catcher = new();
    automatic uvm_queue #(logic [7:0]) four = new("four");
    automatic uvm_queue #(bit [7:0]) two = new("two");
    automatic uvm_queue #(string) text = new("text");
    automatic uvm_queue #(color_t) color = new("color");
    automatic uvm_queue #(uvm_object) handle = new("handle");
    color_t c;
    uvm_report_cb::add(null, catcher);
    $display("UT: four front %0d warnings %0d", four.pop_front() === 8'hxx, catcher.warnings);
    $display("UT: four back %0d warnings %0d", four.pop_back() === 8'hxx, catcher.warnings);
    $display("UT: two front %0d warnings %0d", two.pop_front() === 8'h00, catcher.warnings);
    $display("UT: text back %0d warnings %0d", text.pop_back() == "", catcher.warnings);
    c = color.pop_front();
    $display("UT: color front %0d warnings %0d", c === 2'bxx, catcher.warnings);
    $display("UT: handle back %0d warnings %0d", handle.pop_back() == null, catcher.warnings);
    two.push_back(8'h5a);
    $display("UT: refilled %0h warnings %0d size %0d", two.pop_front(), catcher.warnings,
             two.size());
    $display("UT: emptied %0d warnings %0d size %0d", two.pop_back() === 8'h00,
             catcher.warnings, two.size());
    two.push_back(8'h3c);
    two.push_back(8'hc3);
    $display("UT: last %0h %0h warnings %0d", two.pop_back(), two.pop_front(), catcher.warnings);
  end
endmodule
