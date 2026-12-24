// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for MEM-BUS-KIND, BUS-PARTIAL-BITS, PREDICTOR-BYTE-ENABLES and
// FIELD-BYTE-LANES. Each line starting with "UT:" is one observation. The
// adapter records every bus operation as kind, address, n_bits and byte
// enables, and the driver keeps bytes that only enabled lanes change.

module ral_bus_controls;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  string ops;

  class bus_txn extends uvm_sequence_item;
    `uvm_object_utils(bus_txn)
    uvm_reg_bus_op op;
    function new(string name = "bus_txn"); super.new(name); endfunction
  endclass

  class bus_adapter extends uvm_reg_adapter;
    int width;
    function new(int width, bit lanes = 1);
      super.new("adapter");
      this.width = width;
      supports_byte_enable = lanes;
    endfunction
    virtual function uvm_sequence_item reg2bus(const ref uvm_reg_bus_op rw);
      bus_txn item = new();
      string kind;
      item.op = rw;
      case (rw.kind)
        UVM_READ: kind = "r";
        UVM_WRITE: kind = "w";
        UVM_BURST_READ: kind = "R";
        UVM_BURST_WRITE: kind = "W";
        default: kind = "?";
      endcase
      ops = {ops, $sformatf(" %s%0h/%0d/%0h", kind, rw.addr, rw.n_bits,
                            rw.byte_en & ((1 << width) - 1))};
      return item;
    endfunction
    virtual function void bus2reg(uvm_sequence_item bus_item, ref uvm_reg_bus_op rw);
      bus_txn item;
      if ($cast(item, bus_item)) rw = item.op;
    endfunction
  endclass

  class bus_driver extends uvm_driver #(bus_txn);
    int width = 1;
    byte unsigned data[uvm_reg_addr_t];
    function new(string name, uvm_component parent); super.new(name, parent); endfunction
    task run_phase(uvm_phase phase);
      bus_txn item;
      forever begin
        seq_item_port.get_next_item(item);
        #1;
        if (item.op.kind inside {UVM_WRITE, UVM_BURST_WRITE}) begin
          for (int i = 0; i < width; i++)
            if (item.op.byte_en[i]) data[item.op.addr + i] = item.op.data[8*i +: 8];
        end else begin
          item.op.data = 0;
          for (int i = 0; i < width; i++)
            if (data.exists(item.op.addr + i)) item.op.data[8*i +: 8] = data[item.op.addr + i];
        end
        item.op.status = UVM_IS_OK;
        seq_item_port.item_done();
      end
    endtask
    function string dump(uvm_reg_addr_t from, int count);
      dump = "";
      for (int i = 0; i < count; i++)
        dump = {dump, data.exists(from + i) ? $sformatf("%2h", data[from + i]) : "--"};
    endfunction
  endclass

  class blk_t extends uvm_reg_block;
    function new(string name); super.new(name, UVM_NO_COVERAGE); endfunction
  endclass

  class reg_t extends uvm_reg;
    string enables;
    function new(string name, int bits); super.new(name, bits, UVM_NO_COVERAGE); endfunction
    protected virtual function void sample(uvm_reg_data_t data, uvm_reg_data_t byte_en,
                                           bit is_read, uvm_reg_map map);
      enables = $sformatf("%0h", byte_en);
    endfunction
    function uvm_reg_field add(string name, int unsigned size, int unsigned lsb,
                               uvm_reg_data_t reset = 0);
      add = new(name);
      add.configure(this, size, lsb, "RW", 0, reset, 1, 0, 1);
    endfunction
  endclass

  class quiet extends uvm_report_catcher;
    int warnings;
    function new(); super.new("quiet"); endfunction
    virtual function action_e catch();
      if (get_severity() == UVM_WARNING) begin warnings++; return CAUGHT; end
      return THROW;
    endfunction
  endclass

  class test extends uvm_test;
    `uvm_component_utils(test)
    uvm_sequencer #(bus_txn) sqr;
    bus_driver driver;
    uvm_reg_predictor #(bus_txn) predictor;
    quiet count = new();
    function new(string name, uvm_component parent); super.new(name, parent); endfunction
    function void build_phase(uvm_phase phase);
      sqr = new("sqr", this);
      driver = new("driver", this);
      predictor = new("predictor", this);
    endfunction
    function void connect_phase(uvm_phase phase);
      driver.seq_item_port.connect(sqr.seq_item_export);
    endfunction

    function string take();
      take = ops;
      ops = "";
    endfunction

    function uvm_reg_map bus(blk_t blk, int width, uvm_endianness_e endian, bit lanes = 1);
      bus_adapter adapter = new(width, lanes);
      bus = blk.create_map("bus", 0, width, endian);
      bus.set_sequencer(sqr, adapter);
      bus.set_auto_predict(1);
      driver.width = width;
      driver.data.delete();
    endfunction

    // Single and burst accesses of a memory with whole-byte locations.
    task bursts(string label, int width, int bits, uvm_endianness_e endian);
      blk_t blk = new({"burst_", label});
      uvm_mem mem = new("mem", 8, bits, "RW", UVM_NO_COVERAGE);
      uvm_status_e status;
      uvm_reg_data_t value;
      uvm_reg_data_t values[];
      uvm_reg_map map;
      blk.configure();
      mem.configure(blk);
      map = bus(blk, width, endian);
      map.add_mem(mem, 'h10);
      blk.lock_model();
      mem.write(status, 0, 'h1234, UVM_FRONTDOOR);
      $display("UT: kind %s write%s, bytes %s", label, take(), driver.dump('h10, 4));
      values = '{'h1234, 'h5678};
      mem.burst_write(status, 0, values, UVM_FRONTDOOR);
      $display("UT: kind %s burst write%s, bytes %s", label, take(), driver.dump('h10, 4));
      mem.read(status, 1, value, UVM_FRONTDOOR);
      $display("UT: kind %s read%s, value %0h", label, take(), value);
      values = new[2];
      mem.burst_read(status, 0, values, UVM_FRONTDOOR);
      $display("UT: kind %s burst read%s, values %0h %0h", label, take(), values[0], values[1]);
    endtask

    // A register and a memory of the given number of bits.
    task widths(int width, int bits);
      blk_t blk = new($sformatf("bits_%0d_%0d", width, bits));
      reg_t rg = new("rg", bits);
      uvm_mem mem = new("mem", 8, bits, "RW", UVM_NO_COVERAGE);
      uvm_status_e status;
      uvm_reg_data_t value;
      uvm_reg_data_t values[];
      uvm_reg_map map;
      uvm_reg_data_t data = 'hfedcba9876543210 & ((64'd1 << bits) - 1);
      blk.configure();
      rg.configure(blk);
      void'(rg.add("value", bits, 0));
      mem.configure(blk);
      map = bus(blk, width, UVM_LITTLE_ENDIAN);
      map.add_reg(rg, 'h00);
      map.add_mem(mem, 'h40);
      blk.lock_model();
      rg.write(status, data, UVM_FRONTDOOR);
      $display("UT: bits %0d on %0d bytes register write%s", bits, width, take());
      rg.read(status, value, UVM_FRONTDOOR);
      $display("UT: bits %0d on %0d bytes register read%s, same %0d", bits, width, take(),
               value == data);
      mem.write(status, 1, data, UVM_FRONTDOOR);
      $display("UT: bits %0d on %0d bytes memory write%s", bits, width, take());
      mem.read(status, 1, value, UVM_FRONTDOOR);
      $display("UT: bits %0d on %0d bytes memory read%s, same %0d", bits, width, take(),
               value == data);
      values = '{data, data ^ 1};
      mem.burst_write(status, 2, values, UVM_FRONTDOOR);
      $display("UT: bits %0d on %0d bytes memory burst write%s", bits, width, take());
    endtask

    // A field with a byte for itself, two fields that share a byte, and a
    // field that has two bytes for itself and starts inside a byte.
    task fields(int width, bit lanes);
      blk_t blk = new($sformatf("lanes_%0d_%0d", width, lanes));
      reg_t rg = new("rg", 32);
      uvm_reg_field field[4];
      uvm_reg_map map;
      uvm_status_e status;
      uvm_reg_data_t value;
      blk.configure();
      rg.configure(blk);
      field[0] = rg.add("low", 8, 0);
      field[1] = rg.add("left", 4, 8);
      field[2] = rg.add("right", 4, 12);
      field[3] = rg.add("cross", 10, 18);
      map = bus(blk, width, UVM_LITTLE_ENDIAN, lanes);
      map.add_reg(rg, 'h00);
      blk.lock_model();
      for (int i = 0; i < 4; i++) driver.data[i] = 8'h11 * (i + 5);
      foreach (field[i]) begin
        void'(rg.predict('h88776655));
        ops = "";
        field[i].write(status, 'h2a5 >> i, UVM_FRONTDOOR);
        $display("UT: lanes %0d on %0d bytes, %s write%s, bytes %s, alone %0d", lanes, width,
                 field[i].get_name(), take(), driver.dump(0, 4),
                 field[i].is_indv_accessible(UVM_FRONTDOOR, map));
        field[i].read(status, value, UVM_FRONTDOOR);
        $display("UT: lanes %0d on %0d bytes, %s read%s, value %0h mirror %0h", lanes, width,
                 field[i].get_name(), take(), value, rg.get_mirrored_value());
      end
    endtask

    function void observe(uvm_access_e kind, uvm_reg_addr_t addr, uvm_reg_data_t data,
                          uvm_reg_byte_en_t byte_en);
      bus_txn item = new();
      item.op.kind = kind;
      item.op.addr = addr;
      item.op.data = data;
      item.op.n_bits = 16;
      item.op.byte_en = byte_en;
      item.op.status = UVM_IS_OK;
      predictor.write(item);
    endfunction

    // Observed accesses of a 32-bit register on a 16-bit bus.
    task prediction();
      blk_t blk = new("observed");
      reg_t rg = new("rg", 32);
      reg_t one = new("one", 16);
      uvm_reg_map map;
      blk.configure();
      rg.configure(blk);
      one.configure(blk);
      for (int i = 0; i < 4; i++) void'(rg.add($sformatf("b%0d", i), 8, 8 * i, 'h11 * (4 - i)));
      for (int i = 0; i < 2; i++) void'(one.add($sformatf("b%0d", i), 8, 8 * i, 'h11 * (2 - i)));
      map = blk.create_map("map", 0, 2, UVM_LITTLE_ENDIAN);
      map.add_reg(rg, 'h20);
      map.add_reg(one, 'h30);
      blk.lock_model();
      blk.reset();
      begin
        bus_adapter adapter = new(2);
        predictor.map = map;
        predictor.adapter = adapter;
      end
      observe(UVM_WRITE, 'h20, 'hbbaa, 'b01);
      observe(UVM_WRITE, 'h22, 'hddcc, 'b10);
      show("write of bytes 0 and 3", rg);
      observe(UVM_WRITE, 'h22, 'hddcc, 'b10);
      observe(UVM_WRITE, 'h20, 'hbbaa, 'b01);
      show("the same in the other order", rg);
      observe(UVM_READ, 'h20, 'hffee, 'b11);
      observe(UVM_READ, 'h22, 'h9988, 'b00);
      show("read of bytes 0 and 1", rg);
      observe(UVM_WRITE, 'h20, 'h2211, '1);
      observe(UVM_WRITE, 'h22, 'h4433, '1);
      show("write of every byte", rg);
      observe(UVM_WRITE, 'h30, 'h6655, 'b10);
      show("one operation, byte 1", one);
    endtask
    function void show(string label, reg_t rg);
      $display("UT: predict %s: mirror %0h enables %s", label, rg.get_mirrored_value(),
               rg.enables);
      rg.reset();
    endfunction

    task run_phase(uvm_phase phase);
      phase.raise_objection(this);
      uvm_report_cb::add(null, count);
      bursts("little", 2, 16, UVM_LITTLE_ENDIAN);
      bursts("big", 2, 16, UVM_BIG_ENDIAN);
      widths(1, 20);
      widths(2, 20);
      widths(4, 20);
      widths(2, 16);
      fields(4, 1);
      fields(2, 1);
      fields(4, 0);
      prediction();
      uvm_report_cb::delete(null, count);
      phase.drop_objection(this);
    endtask
  endclass

  initial run_test("test");
endmodule
