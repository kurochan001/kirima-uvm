// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0007 (MAP). A 32-bit register sits at offset 'h20 of a
// byte-addressed child map, which is a submap at 'h40 of a byte-addressed root
// map at 'h100. An empty map of the child block, with the child's width, is a
// second submap at 'h80. Each case sets the two bus widths, prints the
// effective widths and the translation of the register, writes 'h11223344
// through the root map's sequencer and reads it back. A driver models a byte-addressed DUT and
// prints each bus operation with its address, size, data and byte enables.

`include "uvm_macros.svh"

module map_controls;
  import uvm_pkg::*;

  class packet extends uvm_sequence_item;
    `uvm_object_utils(packet)
    uvm_reg_bus_op op;
    function new(string name = "packet");
      super.new(name);
    endfunction
  endclass

  class adapter extends uvm_reg_adapter;
    `uvm_object_utils(adapter)
    function new(string name = "adapter");
      super.new(name);
      supports_byte_enable = 1;
    endfunction
    virtual function uvm_sequence_item reg2bus(const ref uvm_reg_bus_op rw);
      packet p = packet::type_id::create("p");
      p.op = rw;
      return p;
    endfunction
    virtual function void bus2reg(uvm_sequence_item bus_item, ref uvm_reg_bus_op rw);
      packet p;
      void'($cast(p, bus_item));
      rw = p.op;
      rw.status = UVM_IS_OK;
    endfunction
  endclass

  class driver extends uvm_driver #(packet);
    `uvm_component_utils(driver)
    byte unsigned bytes[uvm_reg_addr_t];
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
    task run_phase(uvm_phase phase);
      forever begin
        string data;
        string kind = "read";
        seq_item_port.get_next_item(req);
        #1;
        // The operation carries n_bits of data; the DUT stores the enabled
        // bytes of a write and returns n_bits of data for a read.
        for (int i = 0; i < req.op.n_bits / 8; i++) begin
          uvm_reg_addr_t a = req.op.addr + uvm_reg_addr_t'(i);
          if (req.op.kind == UVM_WRITE && req.op.byte_en[i]) bytes[a] = req.op.data[8*i+:8];
          if (req.op.kind == UVM_READ) begin
            if (bytes.exists(a)) req.op.data[8*i+:8] = bytes[a];
            else req.op.data[8*i+:8] = 0;
          end
          data = {$sformatf("%h", req.op.data[8*i+:8]), data};
        end
        if (req.op.kind == UVM_WRITE) kind = "write";
        $display("UT:   %s addr %h bits %0d data [%s] byte_en %b", kind, req.op.addr,
                 req.op.n_bits, data, req.op.byte_en[3:0]);
        seq_item_port.item_done();
      end
    endtask
  endclass

  class block extends uvm_reg_block;
    function new(string name = "block");
      super.new(name, UVM_NO_COVERAGE);
    endfunction
  endclass

  class test extends uvm_test;
    `uvm_component_utils(test)
    uvm_sequencer #(packet) sequencer;
    driver bus;
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
      sequencer = new("sequencer", this);
      bus = driver::type_id::create("bus", this);
    endfunction

    function void connect_phase(uvm_phase phase);
      bus.seq_item_port.connect(sequencer.seq_item_export);
    endfunction

    task exercise(string name, int unsigned root_width, int unsigned child_width);
      block root = new(name);
      block child = new("child");
      uvm_reg r = new("r", 32, UVM_NO_COVERAGE);
      uvm_reg_field f = new("f");
      uvm_reg_map outer;
      uvm_reg_map inner;
      uvm_reg_map spare;
      uvm_reg_addr_t addrs[];
      uvm_status_e status;
      uvm_reg_data_t value;
      int transfer;
      string text;
      root.configure();
      child.configure(root);
      r.configure(child);
      f.configure(r, 32, 0, "RW", 0, 0, 1, 0, 1);
      outer = root.create_map("outer", 'h100, root_width, UVM_LITTLE_ENDIAN, 1);
      inner = child.create_map("inner", 0, child_width, UVM_LITTLE_ENDIAN, 1);
      spare = child.create_map("spare", 0, child_width, UVM_LITTLE_ENDIAN, 1);
      inner.add_reg(r, 'h20);
      outer.add_submap(inner, 'h40);
      outer.add_submap(spare, 'h80);
      outer.set_sequencer(sequencer, adapter::type_id::create("adapter"));
      outer.set_auto_predict(1);
      root.lock_model();
      bus.bytes.delete();
      transfer = inner.get_physical_addresses('h20, 0, 4, addrs);
      foreach (addrs[i]) text = {text, $sformatf(" %h", addrs[i])};
      $display("UT: root %0d child %0d effective %0d empty %0d transfer %0d addresses%s",
               root_width, child_width, inner.get_n_bytes(), spare.get_n_bytes(), transfer, text);
      r.write(status, 'h11223344);
      text = "";
      foreach (bus.bytes[a]) text = {text, $sformatf(" %h:%h", a, bus.bytes[a])};
      $display("UT:   dut%s", text);
      r.read(status, value);
      $display("UT:   read %h mirror %h", value[31:0], r.get_mirrored_value() & 64'hffffffff);
    endtask

    task run_phase(uvm_phase phase);
      phase.raise_objection(this);
      exercise("same", 4, 4);
      exercise("narrow_root", 2, 4);
      exercise("narrow_child", 4, 2);
      phase.drop_objection(this);
    endtask
  endclass

  initial run_test("test");
endmodule
