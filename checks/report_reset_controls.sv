// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0031 (REPORT-RESET). A report object gets a verbosity,
// an action, a file and a severity override for severity and id pairs, and a
// verbosity for an id alone. The controls print the settings and the
// severity with which a catcher sees an error of the overridden pair, before
// and after reset_report_handler.
`include "uvm_macros.svh"
module report_reset_controls;
  import uvm_pkg::*;
  class severity_catcher extends uvm_report_catcher;
    uvm_severity seen;
    function new();
      super.new("severity_catcher");
    endfunction
    virtual function action_e catch();
      if (get_id() == "PAIR") begin
        seen = get_severity();
        return CAUGHT;
      end
      return THROW;
    endfunction
  endclass
  uvm_report_object reporter;
  severity_catcher catcher;
  UVM_FILE fd;
  function automatic void show(string when);
    catcher.seen = UVM_FATAL;
    reporter.uvm_report_error("PAIR", "error of the overridden pair", UVM_NONE);
    $display("UT: %s pair_verbosity %0d pair_action %0d pair_file %0d error_seen_as %s id_verbosity %0d",
             when, reporter.get_report_verbosity_level(UVM_INFO, "PAIR"),
             reporter.get_report_action(UVM_WARNING, "PAIR"),
             reporter.get_report_file_handle(UVM_INFO, "PAIR") == fd, catcher.seen.name(),
             reporter.get_report_verbosity_level(UVM_INFO, "ID"));
  endfunction
  initial begin
    reporter = new("reporter");
    catcher = new();
    uvm_report_cb::add(null, catcher);
    fd = $fopen("report_reset_controls.log", "w");
    reporter.set_report_severity_id_verbosity(UVM_INFO, "PAIR", UVM_DEBUG);
    reporter.set_report_severity_id_action(UVM_WARNING, "PAIR", UVM_NO_ACTION);
    reporter.set_report_severity_id_file(UVM_INFO, "PAIR", fd);
    reporter.set_report_severity_id_override(UVM_ERROR, "PAIR", UVM_INFO);
    reporter.set_report_id_verbosity("ID", UVM_HIGH);
    show("before");
    reporter.reset_report_handler();
    show("after");
    $fclose(fd);
  end
endmodule
