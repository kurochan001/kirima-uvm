// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0034 (TIME-NAME). The controls construct uvm_time and
// uvm_tlm_time without a name and with one, print the names, and decrement
// an unnamed time by a negative value. A report catcher prints the message
// of the error, which names the time.
`include "uvm_macros.svh"
module time_name_controls;
  import uvm_pkg::*;
  class show_error extends uvm_report_catcher;
    function new(); super.new("show_error"); endfunction
    virtual function action_e catch();
      if (get_id() != "UVM/TLM/TIMENEG") return THROW;
      $display("UT: %s %s", get_id(), get_message());
      return CAUGHT;
    endfunction
  endclass
  initial begin
    automatic show_error c = new();
    automatic uvm_time plain = new();
    automatic uvm_tlm_time tlm = new();
    automatic uvm_time named = new("named");
    uvm_report_cb::add(null, c);
    $display("UT: uvm_time %s uvm_tlm_time %s named %s", plain.get_name(), tlm.get_name(),
             named.get_name());
    plain.decr(-1.0, 1ns, 1.0e-9);
  end
endmodule
