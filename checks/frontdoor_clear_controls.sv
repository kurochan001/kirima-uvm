// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for FRONTDOOR-CLEAR. Each line starting with "UT:" is one
// observation. The official release stops at the first set_frontdoor(null)
// of a register.

`include "uvm_macros.svh"

module frontdoor_clear_controls;
  import uvm_pkg::*;

  class front extends uvm_reg_frontdoor;
    int accesses;
    function new(string name = "front"); super.new(name); endfunction
    virtual task body();
      accesses++;
      rw_info.set_status(UVM_IS_OK);
    endtask
  endclass

  class word_reg extends uvm_reg;
    uvm_reg_field f;
    function new(string name); super.new(name, 16, UVM_NO_COVERAGE); endfunction
    function void build();
      f = new("f");
      f.configure(this, 16, 0, "RW", 0, 0, 1, 0, 1);
    endfunction
  endclass

  class block extends uvm_reg_block;
    function new(string name); super.new(name, UVM_NO_COVERAGE); endfunction
  endclass

  block b;
  uvm_reg_map one, two;
  word_reg r, alone;
  uvm_mem m;
  front f1, f2, f3;

  function automatic string kind(uvm_reg_frontdoor f);
    return f == null ? "none" : f.get_name();
  endfunction

  function automatic void show(string label);
    $display("UT: %s: register %s and %s, other register %s, memory %s", label,
             kind(r.get_frontdoor(one)), kind(r.get_frontdoor(two)), kind(alone.get_frontdoor()),
             kind(m.get_frontdoor()));
  endfunction

  initial begin
    uvm_status_e status;
    b = new("b");
    one = b.create_map("one", 0, 2, UVM_LITTLE_ENDIAN, 0);
    two = b.create_map("two", 0, 2, UVM_LITTLE_ENDIAN, 0);
    r = new("r"); r.build(); r.configure(b);
    alone = new("alone"); alone.build(); alone.configure(b);
    m = new("m", 4, 16, "RW", UVM_NO_COVERAGE); m.configure(b);
    one.add_reg(r, 0); two.add_reg(r, 0); one.add_reg(alone, 1); one.add_mem(m, 8);
    b.lock_model();
    f1 = new("f1"); f2 = new("f2"); f3 = new("f3");
    show("at first");
    r.set_frontdoor(f1, one); r.set_frontdoor(f2, two);
    alone.set_frontdoor(f3); m.set_frontdoor(f3);
    show("frontdoors set");
    r.write(status, 'h1234, UVM_FRONTDOOR, one);
    $display("UT: write %s, accesses %0d and %0d", status.name(), f1.accesses, f2.accesses);
    m.set_frontdoor(null);
    show("memory cleared");
    r.set_frontdoor(null, one);
    show("register cleared in one map");
    r.write(status, 'h5678, UVM_FRONTDOOR, two);
    $display("UT: write %s, accesses %0d and %0d", status.name(), f1.accesses, f2.accesses);
    alone.set_frontdoor(null);
    show("other register cleared");
    r.set_frontdoor(f1, one);
    show("register set again");
    r.write(status, 'h9abc, UVM_FRONTDOOR, one);
    $display("UT: write %s, accesses %0d and %0d", status.name(), f1.accesses, f2.accesses);
    $finish;
  end
endmodule
