// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0017 (PREDICTOR-NAME). A predictor of a registered bus
// type prints its type name and predicts one write on every build. Built
// without -DPREDICTOR_NAME_OFFICIAL, a second predictor uses a bus type with
// no registration of its own, which needs the fix mode.

`include "uvm_macros.svh"

module predictor_name_controls;
  import uvm_pkg::*;

  class packet extends uvm_sequence_item;
    `uvm_object_utils(packet)
    bit [7:0] addr, data;
    function new(string name = "packet");
      super.new(name);
    endfunction
  endclass

  // No registration macro: type_id is that of uvm_sequence_item.
  class bare_packet extends packet;
    function new(string name = "bare_packet");
      super.new(name);
    endfunction
  endclass

  class adapter extends uvm_reg_adapter;
    `uvm_object_utils(adapter)
    function new(string name = "adapter");
      super.new(name);
    endfunction
    virtual function uvm_sequence_item reg2bus(const ref uvm_reg_bus_op rw);
      return null;
    endfunction
    virtual function void bus2reg(uvm_sequence_item bus_item, ref uvm_reg_bus_op rw);
      packet p;
      void'($cast(p, bus_item));
      rw.kind = UVM_WRITE;
      rw.addr = p.addr;
      rw.data = p.data;
      rw.n_bits = 8;
      rw.status = UVM_IS_OK;
    endfunction
  endclass

  class reg8 extends uvm_reg;
    `uvm_object_utils(reg8)
    rand uvm_reg_field f;
    function new(string name = "reg8");
      super.new(name, 8, UVM_NO_COVERAGE);
    endfunction
    virtual function void build();
      f = uvm_reg_field::type_id::create("f");
      f.configure(this, 8, 0, "RW", 0, 0, 1, 1, 0);
    endfunction
  endclass

  class block extends uvm_reg_block;
    `uvm_object_utils(block)
    reg8 r;
    function new(string name = "block");
      super.new(name, UVM_NO_COVERAGE);
    endfunction
    virtual function void build();
      r = reg8::type_id::create("r");
      r.configure(this);
      r.build();
      default_map = create_map("map", 0, 1, UVM_LITTLE_ENDIAN);
      default_map.add_reg(r, 'h10);
      lock_model();
    endfunction
  endclass

  initial begin
    automatic block b = new("b");
    automatic adapter a = new("a");
    automatic uvm_reg_predictor #(packet) p = new("p", null);
    automatic packet tr = new("tr");

    b.build();
    p.map = b.default_map;
    p.adapter = a;
    tr.addr = 'h10;
    tr.data = 'h5a;
    p.write(tr);
    $display("UT: %s mirrored %h", p.get_type_name(), b.r.get_mirrored_value());

`ifndef PREDICTOR_NAME_OFFICIAL
    begin
      automatic uvm_reg_predictor #(bare_packet) q = new("q", null);
      automatic bare_packet bare = new("bare");
      q.map = b.default_map;
      q.adapter = a;
      bare.addr = 'h10;
      bare.data = 'hc3;
      q.write(bare);
      $display("UT: bare %s mirrored %h", q.get_type_name(), b.r.get_mirrored_value());
    end
`endif
  end
endmodule
