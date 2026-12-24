// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for REG-HOOK-ORDER, HOOK-MAP, MEM-POST-WRITE-ORDER,
// MEM-SAMPLE-COUNT and VREG-FIELD-POST-ORDER. Each line starting with "UT:"
// is one observation. Every map has a user frontdoor with its own storage,
// so the trace shows which map an access used. In a trace, R and r are the
// pre and post methods of a register, C and c the callbacks on it, F and f,
// D and d those of a field, M and m, K and k those of a memory or a virtual
// field, and 1 and 2 the frontdoors of the first and the second map.

module ral_hook_controls;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  string trace;

  class counter extends uvm_report_catcher;
    int warnings, errors;
    function new(); super.new("counter"); endfunction
    virtual function action_e catch();
      if (get_severity() == UVM_WARNING) begin warnings++; return CAUGHT; end
      if (get_severity() == UVM_ERROR) begin errors++; return CAUGHT; end
      return THROW;
    endfunction
    function string take();
      take = $sformatf("w%0d e%0d", warnings, errors);
      warnings = 0;
      errors = 0;
    endfunction
  endclass

  class door extends uvm_reg_frontdoor;
    string mark;
    uvm_reg_data_t data[uvm_reg_addr_t];
    function new(string mark); super.new({"door", mark}); this.mark = mark; endfunction
    virtual task body();
      uvm_reg_addr_t at = rw_info.get_element_kind() == UVM_MEM ? rw_info.get_offset() : 0;
      trace = {trace, mark};
      #1;
      for (int i = 0; i < rw_info.get_value_size(); i++)
        if (rw_info.get_kind() == UVM_WRITE) data[at + i] = rw_info.get_value(i);
        else rw_info.set_value(data.exists(at + i) ? data[at + i] : 0, i);
      rw_info.set_status(UVM_IS_OK);
    endtask
  endclass

  class blk_t extends uvm_reg_block;
    int samples;
    function new(string name); super.new(name, UVM_NO_COVERAGE); endfunction
    protected virtual function void sample(uvm_reg_addr_t offset, bit is_read, uvm_reg_map map);
      samples++;
    endfunction
  endclass

  class field_t extends uvm_reg_field;
    uvm_reg_data_t seen;
    function new(string name); super.new(name); endfunction
    virtual task pre_write(uvm_reg_item rw); trace = {trace, "F"}; seen = rw.get_value(0); endtask
    virtual task pre_read(uvm_reg_item rw); trace = {trace, "F"}; endtask
    virtual task post_write(uvm_reg_item rw); trace = {trace, "f"}; endtask
    virtual task post_read(uvm_reg_item rw); trace = {trace, "f"}; endtask
  endclass

  class reg_t extends uvm_reg;
    bit change;
    function new(string name); super.new(name, 8, UVM_NO_COVERAGE); endfunction
    virtual task pre_write(uvm_reg_item rw);
      trace = {trace, "R"};
      if (change) rw.set_value('h5a, 0);
    endtask
    virtual task pre_read(uvm_reg_item rw); trace = {trace, "R"}; endtask
    virtual task post_write(uvm_reg_item rw); trace = {trace, "r"}; endtask
    virtual task post_read(uvm_reg_item rw); trace = {trace, "r"}; endtask
  endclass

  // A memory whose post_write replaces a failed status and which records the
  // offsets that it samples.
  class mem_t extends uvm_mem;
    string offsets;
    function new(string name); super.new(name, 16, 8, "RW", UVM_NO_COVERAGE); endfunction
    virtual task post_write(uvm_reg_item rw);
      trace = {trace, "m"};
      if (rw.get_status() == UVM_NOT_OK) rw.set_status(UVM_HAS_X);
    endtask
    virtual task post_read(uvm_reg_item rw); trace = {trace, "m"}; endtask
    protected virtual function void sample(uvm_reg_addr_t offset, bit is_read, uvm_reg_map map);
      offsets = {offsets, $sformatf(" %s%0d", is_read ? "r" : "w", offset)};
    endfunction
  endclass

  class hooks extends uvm_reg_cbs;
    string pre, post;
    uvm_reg_map redirect;
    bit fail;
    function new(string pre, string post);
      super.new({"hooks_", pre});
      this.pre = pre;
      this.post = post;
    endfunction
    virtual task pre_write(uvm_reg_item rw);
      trace = {trace, pre};
      if (redirect != null) rw.set_map(redirect);
    endtask
    virtual task pre_read(uvm_reg_item rw);
      trace = {trace, pre};
      if (redirect != null) rw.set_map(redirect);
    endtask
    virtual task post_write(uvm_reg_item rw);
      trace = {trace, post};
      if (fail) rw.set_status(UVM_NOT_OK);
    endtask
    virtual task post_read(uvm_reg_item rw); trace = {trace, post}; endtask
  endclass

  class vfield_t extends uvm_vreg_field;
    function new(string name); super.new(name); endfunction
    virtual task post_write(longint unsigned idx, uvm_reg_data_t wdat, uvm_door_e path,
                            uvm_reg_map map, ref uvm_status_e status);
      trace = {trace, "m"};
    endtask
    virtual task post_read(longint unsigned idx, ref uvm_reg_data_t rdat, uvm_door_e path,
                           uvm_reg_map map, ref uvm_status_e status);
      trace = {trace, "m"};
    endtask
  endclass

  class vhooks extends uvm_vreg_field_cbs;
    function new(); super.new("vhooks"); endfunction
    virtual task post_write(uvm_vreg_field field, longint unsigned idx, uvm_reg_data_t wdat,
                            uvm_door_e path, uvm_reg_map map, ref uvm_status_e status);
      trace = {trace, "k"};
    endtask
    virtual task post_read(uvm_vreg_field field, longint unsigned idx, ref uvm_reg_data_t rdat,
                           uvm_door_e path, uvm_reg_map map, ref uvm_status_e status);
      trace = {trace, "k"};
    endtask
  endclass

  class test extends uvm_test;
    `uvm_component_utils(test)
    uvm_sequencer #(uvm_sequence_item) sqr;
    counter count = new();
    function new(string name, uvm_component parent); super.new(name, parent); endfunction
    function void build_phase(uvm_phase phase);
      sqr = new("sqr", this);
    endfunction

    // One register with two fields in two maps, and a third map without it.
    task registers();
      blk_t blk = new("regs");
      reg_t rg = new("rg");
      field_t lo = new("lo");
      field_t hi = new("hi");
      door one = new("1");
      door two = new("2");
      hooks on_reg = new("C", "c");
      hooks on_field = new("D", "d");
      uvm_reg_map first, second, empty;
      uvm_status_e status;
      uvm_reg_data_t value;
      blk.configure();
      rg.configure(blk);
      lo.configure(rg, 4, 0, "RW", 0, 0, 1, 0, 0);
      hi.configure(rg, 4, 4, "RW", 0, 0, 1, 0, 0);
      first = blk.create_map("first", 0, 1, UVM_LITTLE_ENDIAN);
      second = blk.create_map("second", 0, 1, UVM_LITTLE_ENDIAN);
      empty = blk.create_map("empty", 0, 1, UVM_LITTLE_ENDIAN);
      first.set_sequencer(sqr);
      second.set_sequencer(sqr);
      first.add_reg(rg, 'h10, "RW", 0, one);
      second.add_reg(rg, 'h20, "RW", 0, two);
      blk.lock_model();
      uvm_callbacks #(uvm_reg, uvm_reg_cbs)::add(rg, on_reg);
      uvm_callbacks #(uvm_reg_field, uvm_reg_cbs)::add(lo, on_field);

      rg.write(status, 'h3c, UVM_FRONTDOOR, first);
      $display("UT: order write %s fields saw %0h %0h stored %0h", take(), lo.seen, hi.seen,
               one.data[0]);
      rg.read(status, value, UVM_FRONTDOOR, first);
      $display("UT: order read %s value %0h", take(), value);
      rg.change = 1;
      rg.write(status, 'h3c, UVM_FRONTDOOR, first);
      $display("UT: order changed write %s fields saw %0h %0h stored %0h", take(), lo.seen,
               hi.seen, one.data[0]);
      rg.change = 0;

      two.data[0] = 'h77;
      on_reg.redirect = second;
      rg.read(status, value, UVM_FRONTDOOR, first);
      $display("UT: map register read %s value %0h", take(), value);
      rg.write(status, 'h21, UVM_FRONTDOOR, first);
      $display("UT: map register write %s stored %0h %0h", take(), one.data[0], two.data[0]);
      on_reg.redirect = null;
      on_field.redirect = second;
      void'(count.take());
      lo.read(status, value, UVM_FRONTDOOR, first);
      $display("UT: map field read %s value %0h", take(), value);
      on_field.redirect = null;
      on_reg.redirect = empty;
      void'(count.take());
      rg.read(status, value, UVM_FRONTDOOR, first);
      $display("UT: map without the register read %s %s, reports %s", take(), status.name(),
               count.take());
      rg.write(status, 'h44, UVM_FRONTDOOR, first);
      $display("UT: map without the register write %s %s, reports %s", take(), status.name(),
               count.take());
      on_reg.redirect = null;
      rg.read(status, value, UVM_FRONTDOOR, second);
      $display("UT: map kept read %s %s value %0h, reports %s", take(), status.name(), value,
               count.take());
    endtask

    // One memory in two maps.
    task memories();
      blk_t blk = new("mems");
      mem_t mem = new("mem");
      door one = new("1");
      door two = new("2");
      hooks on_mem = new("K", "k");
      uvm_reg_map first, second;
      uvm_status_e status;
      uvm_reg_data_t value;
      uvm_reg_data_t values[];
      blk.configure();
      mem.configure(blk);
      first = blk.create_map("first", 0, 1, UVM_LITTLE_ENDIAN);
      second = blk.create_map("second", 0, 1, UVM_LITTLE_ENDIAN);
      first.set_sequencer(sqr);
      second.set_sequencer(sqr);
      first.add_mem(mem, 'h100, "RW", 0, one);
      second.add_mem(mem, 'h200, "RW", 0, two);
      blk.lock_model();
      uvm_callbacks #(uvm_mem, uvm_reg_cbs)::add(mem, on_mem);

      on_mem.redirect = second;
      mem.write(status, 3, 'h61, UVM_FRONTDOOR, first);
      $display("UT: map memory write %s", take());
      mem.read(status, 3, value, UVM_FRONTDOOR, first);
      $display("UT: map memory read %s value %0h", take(), value);
      on_mem.redirect = null;

      on_mem.fail = 1;
      mem.write(status, 3, 'h62, UVM_FRONTDOOR, first);
      $display("UT: post memory write %s %s", take(), status.name());
      on_mem.fail = 0;
      mem.write(status, 3, 'h63, UVM_FRONTDOOR, first);
      $display("UT: post memory write without a failure %s %s", take(), status.name());
      mem.read(status, 3, value, UVM_FRONTDOOR, first);
      $display("UT: post memory read %s %s", take(), status.name());

      mem.offsets = "";
      blk.samples = 0;
      mem.write(status, 2, 'h11, UVM_FRONTDOOR, first);
      $display("UT: sample write%s, block %0d", mem.offsets, blk.samples);
      mem.offsets = "";
      blk.samples = 0;
      mem.read(status, 15, value, UVM_FRONTDOOR, first);
      $display("UT: sample read of the last location%s, block %0d", mem.offsets, blk.samples);
      mem.offsets = "";
      blk.samples = 0;
      values = '{'h1, 'h2, 'h3};
      mem.burst_write(status, 4, values, UVM_FRONTDOOR, first);
      $display("UT: sample burst write%s, block %0d", mem.offsets, blk.samples);
      mem.offsets = "";
      blk.samples = 0;
      values = new[2];
      mem.burst_read(status, 4, values, UVM_FRONTDOOR, first);
      $display("UT: sample burst read%s, block %0d", mem.offsets, blk.samples);
      void'(take());
    endtask

    // A virtual register with one field, accessed by itself and through the
    // register.
    task virtual_fields();
      blk_t blk = new("vregs");
      uvm_mem mem = new("mem", 8, 8, "RW", UVM_NO_COVERAGE);
      uvm_vreg vrg = new("vrg", 8);
      vfield_t vf = new("vf");
      vhooks on_field = new();
      door one = new("1");
      uvm_reg_map first;
      uvm_status_e status;
      uvm_reg_data_t value;
      blk.configure();
      mem.configure(blk);
      first = blk.create_map("first", 0, 1, UVM_LITTLE_ENDIAN);
      first.set_sequencer(sqr);
      first.add_mem(mem, 'h100, "RW", 0, one);
      vrg.configure(blk, mem, 2, 0, 1);
      vf.configure(vrg, 8, 0);
      blk.lock_model();
      uvm_callbacks #(uvm_vreg_field, uvm_vreg_field_cbs)::add(vf, on_field);
      vf.write(1, status, 'h5, UVM_FRONTDOOR, first);
      $display("UT: virtual field write %s stored %0h", take(), one.data[1]);
      vf.read(1, status, value, UVM_FRONTDOOR, first);
      $display("UT: virtual field read %s value %0h", take(), value);
      vrg.write(1, status, 'h6, UVM_FRONTDOOR, first);
      $display("UT: virtual register write %s stored %0h", take(), one.data[1]);
      vrg.read(1, status, value, UVM_FRONTDOOR, first);
      $display("UT: virtual register read %s value %0h", take(), value);
    endtask

    function string take();
      take = trace;
      trace = "";
    endfunction

    task run_phase(uvm_phase phase);
      phase.raise_objection(this);
      uvm_report_cb::add(null, count);
      registers();
      memories();
      virtual_fields();
      uvm_report_cb::delete(null, count);
      phase.drop_objection(this);
    endtask
  endclass

  initial run_test("test");
endmodule
