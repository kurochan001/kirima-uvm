// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for BACKDOOR-INHERIT, BACKDOOR-READ-PREDICT, BACKDOOR-CODEC and
// PREDICTOR-TARGET. Each line starting with "UT:" is one observation. The
// backdoors keep their own storage, and the predictor is called directly
// with observed bus transactions.

module ral_backdoor_controls;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  class blk_t extends uvm_reg_block;
    function new(string name); super.new(name, UVM_NO_COVERAGE); endfunction
  endclass

  class reg_t extends uvm_reg;
    int samples;
    function new(string name); super.new(name, 8, UVM_NO_COVERAGE); endfunction
    protected virtual function void sample(uvm_reg_data_t data, uvm_reg_data_t byte_en,
                                           bit is_read, uvm_reg_map map);
      samples++;
    endfunction
    function uvm_reg_field add(string name, int unsigned size, int unsigned lsb, string access,
                               uvm_reg_data_t reset = 0);
      add = new(name);
      add.configure(this, size, lsb, access, 0, reset, 1, 0, 0);
    endfunction
  endclass

  class store extends uvm_reg_backdoor;
    uvm_reg_data_t data[uvm_reg_addr_t];
    function new(string name); super.new(name); endfunction
    function uvm_reg_addr_t base(uvm_reg_item rw);
      return rw.get_element_kind() == UVM_MEM ? rw.get_offset() : 0;
    endfunction
    virtual task write(uvm_reg_item rw);
      do_pre_write(rw);
      for (int i = 0; i < rw.get_value_size(); i++) data[base(rw) + i] = rw.get_value(i);
      rw.set_status(UVM_IS_OK);
      do_post_write(rw);
    endtask
    virtual task read(uvm_reg_item rw);
      do_pre_read(rw);
      for (int i = 0; i < rw.get_value_size(); i++)
        rw.set_value(data.exists(base(rw) + i) ? data[base(rw) + i] : 0, i);
      rw.set_status(UVM_IS_OK);
      do_post_read(rw);
    endtask
  endclass

  // Adds and then flips bits, so the order of two callbacks matters.
  class codec extends uvm_reg_cbs;
    uvm_reg_data_t plus, flip;
    uvm_reg_data_t before_write, after_read;
    function new(string name, uvm_reg_data_t plus, uvm_reg_data_t flip);
      super.new(name);
      this.plus = plus;
      this.flip = flip;
    endfunction
    virtual task pre_write(uvm_reg_item rw); before_write = rw.get_value(0); endtask
    virtual task post_read(uvm_reg_item rw); after_read = rw.get_value(0); endtask
    virtual function void encode(ref uvm_reg_data_t data[]);
      foreach (data[i]) data[i] = ((data[i] + plus) ^ flip) & 'hff;
    endfunction
    virtual function void decode(ref uvm_reg_data_t data[]);
      foreach (data[i]) data[i] = ((data[i] ^ flip) - plus) & 'hff;
    endfunction
  endclass

  class bus_txn extends uvm_sequence_item;
    `uvm_object_utils(bus_txn)
    uvm_reg_bus_op op;
    function new(string name = "bus_txn"); super.new(name); endfunction
  endclass

  class bus_adapter extends uvm_reg_adapter;
    function new(); super.new("adapter"); endfunction
    virtual function uvm_sequence_item reg2bus(const ref uvm_reg_bus_op rw);
      bus_txn item = new();
      item.op = rw;
      return item;
    endfunction
    virtual function void bus2reg(uvm_sequence_item bus_item, ref uvm_reg_bus_op rw);
      bus_txn item;
      if (!$cast(item, bus_item)) return;
      rw = item.op;
    endfunction
  endclass

  class predictor_t extends uvm_reg_predictor #(bus_txn);
    `uvm_component_utils(predictor_t)
    uvm_object target;
    bit change;
    function new(string name, uvm_component parent); super.new(name, parent); endfunction
    virtual function void pre_predict(uvm_reg_item rw);
      if (target != null) rw.set_element(target);
      if (change) rw.set_value('h77, 0);
    endfunction
  endclass

  class test extends uvm_test;
    `uvm_component_utils(test)
    predictor_t predictor;
    function new(string name, uvm_component parent); super.new(name, parent); endfunction
    function void build_phase(uvm_phase phase);
      predictor = new("predictor", this);
    endfunction

    function string which(uvm_reg_backdoor bkdr);
      return bkdr == null ? "none" : bkdr.get_name();
    endfunction

    // A register and a memory in a child block.
    task inheritance();
      blk_t top = new("top");
      blk_t kid = new("kid");
      reg_t rg = new("rg");
      uvm_mem mem = new("mem", 8, 8, "RW", UVM_NO_COVERAGE);
      store outer = new("outer");
      store inner = new("inner");
      store own = new("own");
      top.configure();
      kid.configure(top);
      rg.configure(kid);
      void'(rg.add("value", 8, 0, "RW"));
      mem.configure(kid);
      top.set_backdoor(outer);
      $display("UT: inherit from the parent: register %s own %s, memory %s own %s",
               which(rg.get_backdoor()), which(rg.get_backdoor(0)),
               which(mem.get_backdoor()), which(mem.get_backdoor(0)));
      kid.set_backdoor(inner);
      $display("UT: inherit after the child block sets one: register %s own %s, memory %s own %s",
               which(rg.get_backdoor()), which(rg.get_backdoor(0)),
               which(mem.get_backdoor()), which(mem.get_backdoor(0)));
      rg.set_backdoor(own);
      mem.set_backdoor(own);
      $display("UT: inherit after their own: register %s own %s, memory %s own %s",
               which(rg.get_backdoor()), which(rg.get_backdoor(0)),
               which(mem.get_backdoor()), which(mem.get_backdoor(0)));
    endtask

    // Backdoor reads of a register with side effects on read.
    task prediction();
      blk_t blk = new("predict");
      reg_t rg = new("rg");
      reg_t plain = new("plain");
      store bkdr = new("bkdr");
      store other = new("other");
      uvm_reg_map map;
      uvm_status_e status;
      uvm_reg_data_t value;
      blk.configure();
      rg.configure(blk);
      void'(rg.add("rc", 2, 0, "RC"));
      void'(rg.add("rs", 2, 2, "RS"));
      void'(rg.add("rw", 2, 4, "RW"));
      void'(rg.add("wo", 2, 6, "WO"));
      plain.configure(blk);
      void'(plain.add("value", 8, 0, "RW"));
      map = blk.create_map("map", 0, 1, UVM_LITTLE_ENDIAN);
      map.add_reg(rg, 0);
      map.add_reg(plain, 1);
      blk.lock_model();
      rg.set_backdoor(bkdr);
      plain.set_backdoor(other);
      bkdr.data[0] = 'h99;
      rg.read(status, value, UVM_BACKDOOR);
      $display("UT: predict read %0h stored %0h mirror %0h", value, bkdr.data[0],
               rg.get_mirrored_value());
      rg.peek(status, value);
      $display("UT: predict peek %0h stored %0h mirror %0h", value, bkdr.data[0],
               rg.get_mirrored_value());
      other.data[0] = 'ha5;
      plain.read(status, value, UVM_BACKDOOR);
      $display("UT: predict plain read %0h stored %0h mirror %0h", value, other.data[0],
               plain.get_mirrored_value());
    endtask

    // Accesses of a memory through a backdoor with encode and decode.
    task codecs();
      blk_t blk = new("codec");
      uvm_mem mem = new("mem", 8, 8, "RW", UVM_NO_COVERAGE);
      store bkdr = new("bkdr");
      codec first = new("first", 1, 'h0f);
      codec second = new("second", 'h10, 'hf0);
      uvm_reg_map map;
      uvm_status_e status;
      uvm_reg_data_t value;
      uvm_reg_data_t values[];
      blk.configure();
      mem.configure(blk);
      map = blk.create_map("map", 0, 1, UVM_LITTLE_ENDIAN);
      map.add_mem(mem, 0);
      blk.lock_model();
      mem.set_backdoor(bkdr);
      mem.write(status, 0, 'h20, UVM_BACKDOOR);
      mem.read(status, 0, value, UVM_BACKDOOR);
      $display("UT: codec none stored %0h read %0h", bkdr.data[0], value);
      uvm_callbacks #(uvm_reg_backdoor, uvm_reg_cbs)::add(bkdr, first);
      mem.write(status, 0, 'h20, UVM_BACKDOOR);
      mem.read(status, 0, value, UVM_BACKDOOR);
      $display("UT: codec one stored %0h read %0h, hooks saw %0h %0h", bkdr.data[0], value,
               first.before_write, first.after_read);
      uvm_callbacks #(uvm_reg_backdoor, uvm_reg_cbs)::add(bkdr, second);
      mem.write(status, 0, 'h20, UVM_BACKDOOR);
      mem.read(status, 0, value, UVM_BACKDOOR);
      $display("UT: codec two stored %0h read %0h, hooks saw %0h %0h", bkdr.data[0], value,
               second.before_write, second.after_read);
      values = '{'h20, 'h30, 'h40};
      mem.burst_write(status, 4, values, UVM_BACKDOOR);
      values = new[3];
      mem.burst_read(status, 4, values, UVM_BACKDOOR);
      $display("UT: codec burst stored %0h %0h %0h read %0h %0h %0h", bkdr.data[4], bkdr.data[5],
               bkdr.data[6], values[0], values[1], values[2]);
    endtask

    function void observe(uvm_access_e kind, uvm_reg_addr_t addr, uvm_reg_data_t data);
      bus_txn item = new();
      item.op.kind = kind;
      item.op.addr = addr;
      item.op.data = data;
      item.op.n_bits = 8;
      item.op.byte_en = '1;
      item.op.status = UVM_IS_OK;
      predictor.write(item);
    endfunction

    // Observed transactions of the register "from" at address 1.
    task redirection();
      blk_t blk = new("observed");
      reg_t from = new("from");
      reg_t to = new("to");
      uvm_reg_field in_to;
      uvm_reg_map map;
      bus_adapter adapter = new();
      blk.configure();
      from.configure(blk);
      void'(from.add("value", 8, 0, "RW", 'h55));
      to.configure(blk);
      in_to = to.add("value", 8, 0, "RW", 'h66);
      map = blk.create_map("map", 0, 1, UVM_LITTLE_ENDIAN);
      map.add_reg(from, 1);
      map.add_reg(to, 2);
      blk.lock_model();
      blk.reset();
      predictor.map = map;
      predictor.adapter = adapter;
      observe(UVM_WRITE, 1, 'h11);
      show("write", from, to);
      predictor.change = 1;
      observe(UVM_WRITE, 1, 'h12);
      show("write with a changed value", from, to);
      predictor.change = 0;
      predictor.target = to;
      observe(UVM_WRITE, 1, 'h13);
      show("redirected write", from, to);
      observe(UVM_READ, 1, 'h14);
      show("redirected read", from, to);
      predictor.target = in_to;
      observe(UVM_WRITE, 1, 'h15);
      show("write with a field as the element", from, to);
      predictor.target = null;
      observe(UVM_WRITE, 1, 'h16);
      show("write after the redirection", from, to);
    endtask
    function void show(string label, reg_t from, reg_t to);
      $display("UT: predictor %s: from %0h to %0h, samples %0d %0d", label,
               from.get_mirrored_value(), to.get_mirrored_value(), from.samples, to.samples);
      from.samples = 0;
      to.samples = 0;
    endfunction

    task run_phase(uvm_phase phase);
      phase.raise_objection(this);
      inheritance();
      prediction();
      codecs();
      redirection();
      phase.drop_objection(this);
    endtask
  endclass

  initial run_test("test");
endmodule
