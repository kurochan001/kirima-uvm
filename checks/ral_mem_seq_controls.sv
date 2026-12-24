// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for MEM-SEQ-NAMES and MEM-WALK-EXCLUDE. Each line starting with
// "UT:" is one observation. Each case builds its own block, so the
// resources of one case do not reach another, and counts the accesses of
// the frontdoor of its memory.

module ral_mem_seq_controls;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  class blk_t extends uvm_reg_block;
    function new(string name); super.new(name, UVM_NO_COVERAGE); endfunction
  endclass

  class storage extends uvm_reg_frontdoor;
    uvm_reg_data_t data[uvm_reg_addr_t];
    int reads, writes;
    function new(string name = "storage"); super.new(name); endfunction
    virtual task body();
      uvm_reg_addr_t at = rw_info.get_offset();
      #1;
      if (rw_info.get_kind() == UVM_WRITE) begin
        writes++;
        data[at] = rw_info.get_value(0) & 'hff;
      end else begin
        reads++;
        rw_info.set_value(data.exists(at) ? data[at] : 0);
      end
      rw_info.set_status(UVM_IS_OK);
    endtask
  endclass

  class errors_t extends uvm_report_catcher;
    int errors;
    function new(); super.new("errors"); endfunction
    virtual function action_e catch();
      if (get_severity() == UVM_ERROR) begin errors++; return CAUGHT; end
      return THROW;
    endfunction
  endclass

  class test extends uvm_test;
    `uvm_component_utils(test)
    uvm_sequencer #(uvm_sequence_item) sqr;
    function new(string name, uvm_component parent); super.new(name, parent); endfunction
    function void build_phase(uvm_phase phase);
      sqr = new("sqr", this);
    endfunction

    // Builds a block with one memory of four eight-bit locations, sets the
    // resources named by block_rsrc and mem_rsrc, runs the walk sequence on
    // the block, and reports the accesses.
    task run_case(string label, string block_rsrc, string mem_rsrc);
      blk_t blk = new(label);
      uvm_mem mem = new("mem", 4, 8, "RW", UVM_NO_COVERAGE);
      storage fd = new();
      uvm_reg_map map;
      errors_t probe = new();
      blk.configure();
      mem.configure(blk);
      map = blk.create_map("map", 0, 1, UVM_LITTLE_ENDIAN);
      map.set_sequencer(sqr);
      map.add_mem(mem, 'h10, "RW", 0, fd);
      blk.lock_model();
      if (block_rsrc != "")
        uvm_resource_db #(bit)::set({"REG::", blk.get_full_name()}, block_rsrc, 1);
      if (mem_rsrc != "")
        uvm_resource_db #(bit)::set({"REG::", mem.get_full_name()}, mem_rsrc, 1);
      uvm_report_cb::add(null, probe);
      begin
        uvm_mem_walk_seq seq = new();
        seq.model = blk;
        seq.start(null);
      end
      uvm_report_cb::delete(null, probe);
      if (block_rsrc == "") block_rsrc = "-";
      if (mem_rsrc == "") mem_rsrc = "-";
      $display("UT: walk %s, block %s, memory %s: reads %0d writes %0d errors %0d",
               label, block_rsrc, mem_rsrc, fd.reads, fd.writes, probe.errors);
    endtask

    task run_phase(uvm_phase phase);
      uvm_mem_single_access_seq access = new();
      uvm_mem_single_walk_seq walk = new();
      uvm_mem_access_seq block_access = new();
      uvm_mem_walk_seq block_walk = new();
      uvm_mem_single_walk_seq named = new("named");
      phase.raise_objection(this);
      $display("UT: names %s %s %s %s %s", access.get_name(), walk.get_name(),
               block_access.get_name(), block_walk.get_name(), named.get_name());
      run_case("plain", "", "");
      run_case("block_walk", "NO_MEM_WALK_TEST", "");
      run_case("block_access", "NO_MEM_ACCESS_TEST", "");
      run_case("block_mem", "NO_MEM_TESTS", "");
      run_case("block_reg", "NO_REG_TESTS", "");
      run_case("mem_walk", "", "NO_MEM_WALK_TEST");
      run_case("mem_access", "", "NO_MEM_ACCESS_TEST");
      phase.drop_objection(this);
    endtask
  endclass

  initial run_test("test");
endmodule
