// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0035 (REPORT-VERBOSITY). Part one sets the verbosity of
// the root to UVM_DEBUG and prints the verbosity that a report catcher sees
// for each package report function called without a verbosity. kirimasim
// evaluates the default of uvm_report with the severity of the previous
// call, so the controls call uvm_report twice with each severity and print
// the second. Part two sets the verbosity of the root to UVM_NONE and counts
// the reports that are not filtered.
`include "uvm_macros.svh"
module report_verbosity_controls;
  import uvm_pkg::*;
  class seen extends uvm_report_catcher;
    int verbosity;
    int count;
    function new(); super.new("seen"); endfunction
    virtual function action_e catch();
      if (get_id() != "kirima") return THROW;
      verbosity = get_verbosity();
      count++;
      return CAUGHT;
    endfunction
  endclass
  initial begin
    automatic seen c = new();
    automatic uvm_root root = uvm_root::get();
    automatic uvm_severity severities[4] = '{UVM_INFO, UVM_WARNING, UVM_ERROR, UVM_FATAL};
    uvm_report_cb::add(null, c);
    root.set_report_verbosity_level(UVM_DEBUG);
    foreach (severities[i]) begin
      uvm_report(severities[i], "kirima", "first");
      uvm_report(severities[i], "kirima", "second");
      $display("UT: uvm_report %s verbosity %0d", severities[i].name(), c.verbosity);
    end
    uvm_report_info("kirima", "info");
    $display("UT: uvm_report_info verbosity %0d", c.verbosity);
    uvm_report_warning("kirima", "warning");
    $display("UT: uvm_report_warning verbosity %0d", c.verbosity);
    uvm_report_error("kirima", "error");
    $display("UT: uvm_report_error verbosity %0d", c.verbosity);
    uvm_report_fatal("kirima", "fatal");
    $display("UT: uvm_report_fatal verbosity %0d", c.verbosity);
    root.set_report_verbosity_level(UVM_NONE);
    foreach (severities[i]) begin
      uvm_report(severities[i], "kirima", "first");
      c.count = 0;
      uvm_report(severities[i], "kirima", "second");
      $display("UT: at_none uvm_report %s shown %0d", severities[i].name(), c.count);
    end
    c.count = 0;
    uvm_report_info("kirima", "info");
    $display("UT: at_none uvm_report_info shown %0d", c.count);
    c.count = 0;
    uvm_report_warning("kirima", "warning");
    $display("UT: at_none uvm_report_warning shown %0d", c.count);
    c.count = 0;
    uvm_report_error("kirima", "error");
    $display("UT: at_none uvm_report_error shown %0d", c.count);
  end
endmodule
