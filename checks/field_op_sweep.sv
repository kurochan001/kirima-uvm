// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Simulation companion to field_op_flags.sv. Use +EXPECT_OFFICIAL for unpatched builds.
// Keep this separate from the pinned suite and its published baseline.
module field_op_sweep;
  import uvm_pkg::*;

  initial begin
    automatic uvm_field_op op = new;
    automatic uvm_root root = uvm_root::get();
    automatic uvm_report_server server = uvm_report_server::get_server();
    automatic bit official = $test$plusargs("EXPECT_OFFICIAL");
    automatic int mismatches = 0;
    automatic int differences = 0;
    automatic int calls = 0;
    automatic int errors = 0;
    uvm_field_flag_t flags;
    int start_errors, delta;
    bit required, predicted;

    root.set_report_severity_action(UVM_ERROR, UVM_DISPLAY);
    for (int extra = 0; extra < 2; extra++) begin
      for (int combo = 0; combo < 128; combo++) begin
        flags = (extra != 0) ? UVM_CHECK_FIELDS : 0;
        if (combo[0]) flags |= UVM_COPY;
        if (combo[1]) flags |= UVM_COMPARE;
        if (combo[2]) flags |= UVM_PRINT;
        if (combo[3]) flags |= UVM_RECORD;
        if (combo[4]) flags |= UVM_PACK;
        if (combo[5]) flags |= UVM_UNPACK;
        if (combo[6]) flags |= UVM_SET;
        required = $countones(combo) >= 2;
        predicted = required && (!official || combo[0]);

        start_errors = server.get_severity_count(UVM_ERROR);
        op.set(flags);
        delta = server.get_severity_count(UVM_ERROR) - start_errors;
        calls++;
        errors += delta;
        if (delta > 1) $display("UT: flags=%0h multiple reports=%0d", flags, delta);
        if ((delta > 0) != required) differences++;
        if ((delta > 0) != predicted) begin
          $display("UT: flags=%0h expected_error=%0d errors=%0d", flags, predicted, delta);
          mismatches++;
        end

        start_errors = server.get_severity_count(UVM_ERROR);
        op.flush();
        op.set(UVM_RECORD);
        if (op.get_op_type() != UVM_RECORD || op.get_op_name() != "record") begin
          $display("UT: reuse failed after flags=%0h", flags);
          mismatches++;
        end
        op.flush();
        if (server.get_severity_count(UVM_ERROR) != start_errors) begin
          $display("UT: unexpected error during reuse after flags=%0h", flags);
          mismatches++;
        end
      end
    end
    $display("UT: calls=%0d errors=%0d rule_differences=%0d model_mismatches=%0d",
             calls, errors, differences, mismatches);
    if (calls != 256 || mismatches != 0) $fatal(1, "field operation sweep failed");
    $finish;
  end
endmodule
