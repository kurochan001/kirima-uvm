// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0008 (ENDIAN). Each case builds a byte-addressed map at
// 'h100 with one register at 'h20, writes and reads it through the map's
// sequencer and prints each bus operation. The driver keeps one data word per
// bus address, so the data of each operation is shown as the map passed it.
// The cases compare little- and big-endian maps for a 64-bit register on
// 4- and 8-byte buses, a 16-bit register with two byte fields on a 1-byte bus,
// a 64-bit register with two 32-bit fields on a 4-byte bus, and a read whose
// operations an order policy sorts by address.

`include "uvm_macros.svh"

module endian_controls;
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

  // Sorts the operations of an access by ascending address.
  class ascending extends uvm_reg_transaction_order_policy;
    function new(string name = "ascending");
      super.new(name);
    endfunction
    virtual function void order(ref uvm_reg_bus_op q[$]);
      for (int i = 1; i < q.size(); i++)
        for (int j = i; j > 0 && q[j-1].addr > q[j].addr; j--) begin
          uvm_reg_bus_op t = q[j];
          q[j] = q[j-1];
          q[j-1] = t;
        end
    endfunction
  endclass

  class driver extends uvm_driver #(packet);
    `uvm_component_utils(driver)
    uvm_reg_data_t words[uvm_reg_addr_t];
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
    task run_phase(uvm_phase phase);
      forever begin
        string kind = "read";
        uvm_reg_data_t mask = 0;
        seq_item_port.get_next_item(req);
        #1;
        for (int i = 0; i < req.op.n_bits / 8; i++) if (req.op.byte_en[i]) mask[8*i+:8] = 8'hff;
        if (req.op.kind == UVM_WRITE) begin
          kind = "write";
          if (!words.exists(req.op.addr)) words[req.op.addr] = 0;
          words[req.op.addr] = (words[req.op.addr] & ~mask) | (req.op.data & mask);
        end
        else if (words.exists(req.op.addr)) req.op.data = words[req.op.addr];
        else req.op.data = 0;
        $display("UT:   %s addr %h bits %0d data %h byte_en %b", kind, req.op.addr[11:0],
                 req.op.n_bits, req.op.data, req.op.byte_en[7:0]);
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

    // A register of reg_bits with fields of field_bits each on a bus of
    // bus_bytes. Writes value to the register, or only to the top field when
    // top_field is set, then reads the register and the lowest field.
    task exercise(string name, uvm_endianness_e endian, int unsigned bus_bytes,
                  int unsigned reg_bits, int unsigned field_bits, bit top_field,
                  bit sorted, uvm_reg_data_t value);
      block root = new(name);
      uvm_reg r = new("r", reg_bits, UVM_NO_COVERAGE);
      uvm_reg_field fields[$];
      uvm_reg_map map;
      uvm_status_e status;
      uvm_reg_data_t got;
      string text;
      root.configure();
      r.configure(root);
      for (int lsb = 0; lsb < reg_bits; lsb += field_bits) begin
        uvm_reg_field f = new($sformatf("f%0d", lsb));
        f.configure(r, field_bits, lsb, "RW", 0, 0, 1, 0, 1);
        fields.push_back(f);
      end
      map = root.create_map("map", 'h100, bus_bytes, endian, 1);
      map.add_reg(r, 'h20);
      map.set_sequencer(sequencer, adapter::type_id::create("adapter"));
      map.set_auto_predict(1);
      if (sorted) begin
        ascending policy = new();
        map.set_transaction_order_policy(policy);
      end
      root.lock_model();
      bus.words.delete();
      $display("UT: %s %s bus %0d register %0d fields %0d", name, endian.name(), bus_bytes,
               reg_bits, field_bits);
      if (top_field) fields[fields.size()-1].write(status, value);
      else r.write(status, value);
      foreach (bus.words[a]) text = {text, $sformatf(" %h:%h", a[11:0], bus.words[a])};
      $display("UT:   dut%s", text);
      r.read(status, got);
      $display("UT:   register %h", got);
      fields[0].read(status, got);
      $display("UT:   low field %h", got);
    endtask

    task run_phase(uvm_phase phase);
      phase.raise_objection(this);
      exercise("split_little", UVM_LITTLE_ENDIAN, 4, 64, 64, 0, 0, 'ha1b2c3d4e5f60718);
      exercise("split_big", UVM_BIG_ENDIAN, 4, 64, 64, 0, 0, 'ha1b2c3d4e5f60718);
      exercise("wide_big", UVM_BIG_ENDIAN, 8, 64, 64, 0, 0, 'ha1b2c3d4e5f60718);
      exercise("byte_fields_little", UVM_LITTLE_ENDIAN, 1, 16, 8, 1, 0, 'h6c);
      exercise("byte_fields_big", UVM_BIG_ENDIAN, 1, 16, 8, 1, 0, 'h6c);
      exercise("word_fields_little", UVM_LITTLE_ENDIAN, 4, 64, 32, 1, 0, 'h11223344);
      exercise("word_fields_big", UVM_BIG_ENDIAN, 4, 64, 32, 1, 0, 'h11223344);
      exercise("sorted_little", UVM_LITTLE_ENDIAN, 1, 32, 32, 0, 1, 'h12345678);
      exercise("sorted_big", UVM_BIG_ENDIAN, 1, 32, 32, 0, 1, 'h12345678);
      phase.drop_objection(this);
    endtask
  endclass

  initial run_test("test");
endmodule
