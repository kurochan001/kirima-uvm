// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for HDL-PATHS-WARNING. See hdl-paths.md. Build with the VPI backend
// of the suite, which counts the calls of the HDL functions.
module automatic hdl_paths_controls;
  import uvm_pkg::*;
  `include "uvm_macros.svh"
  import "DPI-C" function void uvm_test_hdl_reset_counts();
  import "DPI-C" function int uvm_test_hdl_count(int operation);
  logic [7:0] live /*verilator public_flat_rw*/;
  logic [7:0] low /*verilator public_flat_rw*/;
  logic [7:0] store [4] /*verilator public_flat_rw*/;

  class one_reg extends uvm_reg;
    uvm_reg_field f;
    function new(string name); super.new(name, 8, UVM_NO_COVERAGE); endfunction
    function void build();
      f = uvm_reg_field::type_id::create("f");
      f.configure(this, 8, 0, "RW", 0, 0, 1, 0, 0);
    endfunction
  endclass
  class block extends uvm_reg_block;
    function new(string name); super.new(name, UVM_NO_COVERAGE); endfunction
    function one_reg add_reg(string name, string path);
      add_reg = new(name);
      add_reg.configure(this, null, path);
      add_reg.build();
    endfunction
  endclass
  // Shows the severity and the text of each report of the sequence.
  class watch extends uvm_report_catcher;
    function new(string name = "watch"); super.new(name); endfunction
    function action_e catch();
      uvm_severity severity = uvm_severity'(get_severity());
      if (get_id() == "uvm_reg_mem_hdl_paths_seq" && severity != UVM_INFO)
        $display("UT:   %s %s", severity.name(), get_message());
      return (severity == UVM_INFO) ? THROW : CAUGHT;
    endfunction
  endclass

  task run(string label, uvm_reg_block blk, string abstractions[$]);
    uvm_reg_mem_hdl_paths_seq seq = new();
    time started = $time;
    $display("UT: %s", label);
    seq.model = blk;
    seq.abstractions = abstractions;
    uvm_test_hdl_reset_counts();
    seq.start(null);
    $display("UT:   checks %0d reads %0d deposits %0d others %0d time %0t", uvm_test_hdl_count(0),
             uvm_test_hdl_count(1), uvm_test_hdl_count(2), uvm_test_hdl_count(3), $time - started);
  endtask

  initial begin
    block good = new("good"), bad = new("bad"), child = new("child");
    one_reg r;
    uvm_mem m;
    watch w = new();
    uvm_report_cb::add(null, w);
    good.configure(null, "hdl_paths_controls");
    r = good.add_reg("live", "live");
    r.add_hdl_path_slice("absent_gate", 0, 8, 1, "GATES");
    m = new("store", 4, 8); m.configure(good, "store");
    good.lock_model();
    bad.configure(null, "hdl_paths_controls");
    r = bad.add_reg("two", "live");
    r.add_hdl_path_slice("absent_a", 0, 4);
    r.add_hdl_path_slice("absent_b", 4, 4);
    r = bad.add_reg("none", "");
    m = new("lost", 4, 8); m.configure(bad, "absent_store");
    child.configure(bad, "");
    r = child.add_reg("inner", "absent_inner");
    bad.lock_model();
    run("good block", good, '{});
    run("good block, other abstraction", good, '{"GATES"});
    run("good block, both abstractions", good, '{"RTL", "GATES"});
    run("bad block", bad, '{});
    $finish;
  end
endmodule
