// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0006 (EXCLUDE). Each case builds a fresh block with a
// register r0 and a memory m0, and a child block sub with r1 and m1, sets one
// exclusion attribute and runs uvm_reg_mem_access_seq on the block. Frontdoors
// and backdoors record the element of every access. Each line prints the
// elements accessed, the calls of the sequence's reset_blk hook and the
// warnings and errors caught, except the frontdoor lock warning.

`include "uvm_macros.svh"

module exclude_controls;
  import uvm_pkg::*;

  int accessed[string];

  class store extends uvm_object;
    uvm_reg_data_t data[uvm_reg_addr_t];
    function new(string name = "store");
      super.new(name);
    endfunction
  endclass

  class frontdoor extends uvm_reg_frontdoor;
    store bank;
    function new(string name = "frontdoor");
      super.new(name);
    endfunction
    virtual task body();
      uvm_reg_addr_t at = rw_info.get_element_kind() == UVM_MEM ? rw_info.get_offset() : 0;
      accessed[rw_info.get_element().get_name()]++;
      #1;
      if (rw_info.get_kind() == UVM_WRITE) bank.data[at] = rw_info.get_value(0);
      else rw_info.set_value(bank.data.exists(at) ? bank.data[at] : 0);
      rw_info.set_status(UVM_IS_OK);
    endtask
  endclass

  class backdoor extends uvm_reg_backdoor;
    store bank;
    function new(string name = "backdoor");
      super.new(name);
    endfunction
    virtual task write(uvm_reg_item rw);
      uvm_reg_addr_t at = rw.get_element_kind() == UVM_MEM ? rw.get_offset() : 0;
      do_pre_write(rw);
      accessed[rw.get_element().get_name()]++;
      #1;
      bank.data[at] = rw.get_value(0);
      rw.set_status(UVM_IS_OK);
      do_post_write(rw);
    endtask
    virtual task read(uvm_reg_item rw);
      uvm_reg_addr_t at = rw.get_element_kind() == UVM_MEM ? rw.get_offset() : 0;
      do_pre_read(rw);
      accessed[rw.get_element().get_name()]++;
      #1;
      rw.set_value(bank.data.exists(at) ? bank.data[at] : 0);
      rw.set_status(UVM_IS_OK);
      do_post_read(rw);
    endtask
  endclass

  class block extends uvm_reg_block;
    function new(string name = "block");
      super.new(name, UVM_NO_COVERAGE);
    endfunction
  endclass

  class counted extends uvm_reg_mem_access_seq;
    int resets;
    function new(string name = "counted");
      super.new(name);
    endfunction
    virtual task reset_blk(uvm_reg_block blk);
      resets++;
    endtask
  endclass

  class catcher extends uvm_report_catcher;
    string caught;
    virtual function action_e catch();
      // The library starts user frontdoors without atomic_lock and warns
      // each time; the warning does not depend on the exclusions.
      if (get_id() == "UVM/REG/FRNTDR") return CAUGHT;
      if (get_severity() inside {UVM_WARNING, UVM_ERROR}) begin
        if (caught != "") caught = {caught, ","};
        caught = {caught, get_id()};
        return CAUGHT;
      end
      return THROW;
    endfunction
  endclass

  class test extends uvm_test;
    `uvm_component_utils(test)
    uvm_sequencer #(uvm_sequence_item) sequencer;
    catcher reports;
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction

    function void add(uvm_reg_block parent, uvm_reg_map map, string suffix);
      uvm_reg r = new({"r", suffix}, 8, UVM_NO_COVERAGE);
      uvm_reg_field f = new("f");
      uvm_mem m = new({"m", suffix}, 4, 8, "RW", UVM_NO_COVERAGE);
      store reg_bank = new();
      store mem_bank = new();
      frontdoor reg_fd = new();
      frontdoor mem_fd = new();
      backdoor reg_bd = new();
      backdoor mem_bd = new();
      r.configure(parent);
      f.configure(r, 8, 0, "RW", 0, 0, 1, 0, 1);
      m.configure(parent);
      reg_fd.bank = reg_bank;
      reg_bd.bank = reg_bank;
      mem_fd.bank = mem_bank;
      mem_bd.bank = mem_bank;
      r.set_backdoor(reg_bd);
      m.set_backdoor(mem_bd);
      map.add_reg(r, 0, "RW", 0, reg_fd);
      map.add_mem(m, 'h10, "RW", 0, mem_fd);
    endfunction

    function block make(string name);
      block top = new(name);
      block sub = new("sub");
      uvm_reg_map map;
      uvm_reg_map sub_map;
      top.configure();
      sub.configure(top);
      map = top.create_map("map", 0, 1, UVM_LITTLE_ENDIAN);
      sub_map = sub.create_map("map", 0, 1, UVM_LITTLE_ENDIAN);
      add(top, map, "0");
      add(sub, sub_map, "1");
      map.add_submap(sub_map, 'h100);
      map.set_sequencer(sequencer);
      map.set_auto_predict(1);
      top.lock_model();
      return top;
    endfunction

    function void build_phase(uvm_phase phase);
      sequencer = new("sequencer", this);
      reports = new();
      uvm_report_cb::add(null, reports);
    endfunction

    task exercise(string name, string where, string attribute);
      block top = make(name);
      counted seq = new();
      string names;
      uvm_reg_block blocks[$];
      uvm_reg_block sub;
      top.get_blocks(blocks);
      sub = blocks[0];
      if (where == "top") uvm_resource_db#(bit)::set({"REG::", top.get_full_name()}, attribute, 1);
      if (where == "sub") uvm_resource_db#(bit)::set({"REG::", sub.get_full_name()}, attribute, 1);
      accessed.delete();
      reports.caught = "";
      seq.model = top;
      seq.start(null);
      foreach (accessed[element]) begin
        if (names != "") names = {names, " "};
        names = {names, element};
      end
      $display("UT: %s on %s accessed [%s] resets %0d reports [%s]", attribute, where, names,
               seq.resets, reports.caught);
    endtask

    task run_phase(uvm_phase phase);
      phase.raise_objection(this);
      exercise("b1", "none", "none");
      exercise("b2", "top", "NO_REG_ACCESS_TEST");
      exercise("b3", "sub", "NO_REG_ACCESS_TEST");
      exercise("b4", "top", "NO_MEM_ACCESS_TEST");
      exercise("b5", "sub", "NO_REG_TESTS");
      phase.drop_objection(this);
    endtask
  endclass

  initial run_test("test");
endmodule
