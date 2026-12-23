// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Compatibility probe. It runs a small environment that uses the factory, the
// configuration database, sequences, TLM, objections, events, barriers,
// policies and a register model, and prints at fixed points the random state
// of the current process, the number of UVM objects created so far and the
// simulation time. Derived classes log each call of a user hook, and the
// wake-up order of concurrent processes is printed.
//
// A performance patch must leave the whole output unchanged on every seed:
// an extra or missing object, process or random call, or a moved #0, changes
// a probe line. checks/compat_probe.py compares the libraries.

`include "uvm_macros.svh"

package compat_probe_pkg;
  import uvm_pkg::*;

  // FNV-1a of the random state of the calling process. Reading the state
  // does not advance it.
  function automatic string state_digest();
    process p = process::self();
    string s = p.get_randstate();
    int unsigned h = 32'h811c9dc5;
    foreach (s[i]) h = (h ^ s[i]) * 32'h01000193;
    return $sformatf("%h", h);
  endfunction

  function automatic void probe(string point);
    $display("PROBE %s t=%0t rs=%s inst=%0d", point, $time, state_digest(),
             uvm_object::get_inst_count());
  endfunction

  function automatic void hook(string name);
    $display("HOOK %s t=%0t inst=%0d", name, $time, uvm_object::get_inst_count());
  endfunction

  class probe_item extends uvm_sequence_item;
    rand bit [15:0] data;
    rand bit [7:0]  addr;
    rand bit        write;
    constraint small_addr { addr < 8; }

    `uvm_object_utils_begin(probe_item)
      `uvm_field_int(data, UVM_ALL_ON)
      `uvm_field_int(addr, UVM_ALL_ON)
      `uvm_field_int(write, UVM_ALL_ON)
    `uvm_object_utils_end

    function new(string name = "probe_item");
      super.new(name);
    endfunction

    function void pre_randomize();
      hook("item.pre_randomize");
    endfunction

    function void post_randomize();
      hook("item.post_randomize");
    endfunction

    virtual function void do_copy(uvm_object rhs);
      hook("item.do_copy");
      super.do_copy(rhs);
    endfunction

    virtual function bit do_compare(uvm_object rhs, uvm_comparer comparer);
      hook("item.do_compare");
      return super.do_compare(rhs, comparer);
    endfunction

    virtual function void do_print(uvm_printer printer);
      hook("item.do_print");
      super.do_print(printer);
    endfunction

    virtual function void do_record(uvm_recorder recorder);
      hook("item.do_record");
      super.do_record(recorder);
    endfunction

    virtual function void do_pack(uvm_packer packer);
      hook("item.do_pack");
      super.do_pack(packer);
    endfunction

    virtual function void do_unpack(uvm_packer packer);
      hook("item.do_unpack");
      super.do_unpack(packer);
    endfunction
  endclass

  // Replaces probe_item through a factory override. The field macros of
  // probe_item define do_execute_op, so the hook is logged here.
  class probe_item2 extends probe_item;
    `uvm_object_utils(probe_item2)

    function new(string name = "probe_item2");
      super.new(name);
    endfunction

    virtual function void do_execute_op(uvm_field_op op);
      hook($sformatf("item.do_execute_op %0h", op.get_op_type()));
      super.do_execute_op(op);
    endfunction
  endclass

  class probe_seq extends uvm_sequence #(probe_item);
    rand int unsigned count;
    constraint few { count inside {[2:4]}; }
    `uvm_object_utils(probe_seq)

    function new(string name = "probe_seq");
      super.new(name);
    endfunction

    virtual task pre_body();
      hook("seq.pre_body");
    endtask

    virtual task post_body();
      hook("seq.post_body");
    endtask

    virtual task pre_do(bit is_item);
      hook($sformatf("seq.pre_do %0d", is_item));
    endtask

    virtual function void mid_do(uvm_sequence_item this_item);
      hook("seq.mid_do");
    endfunction

    virtual function void post_do(uvm_sequence_item this_item);
      hook("seq.post_do");
    endfunction

    virtual task body();
      probe("seq.body");
      repeat (count) begin
        `uvm_do_with(req, { write == 1; })
        probe("seq.item");
      end
    endtask
  endclass

  class probe_driver extends uvm_driver #(probe_item);
    uvm_analysis_port #(probe_item) ap;
    bit [15:0] memory[bit [7:0]];
    `uvm_component_utils(probe_driver)

    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
      ap = new("ap", this);
      probe("driver.build");
    endfunction

    task run_phase(uvm_phase phase);
      forever begin
        seq_item_port.get_next_item(req);
        probe("driver.get");
        if (req.write) memory[req.addr] = req.data;
        else req.data = memory.exists(req.addr) ? memory[req.addr] : 0;
        `uvm_info("DRV", req.sprint(), UVM_MEDIUM)
        ap.write(req);
        #1;
        seq_item_port.item_done();
      end
    endtask
  endclass

  class probe_scoreboard extends uvm_component;
    uvm_tlm_analysis_fifo #(probe_item) fifo;
    int unsigned seen;
    `uvm_component_utils(probe_scoreboard)

    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
      fifo = new("fifo", this);
    endfunction

    task run_phase(uvm_phase phase);
      probe_item got, copy;
      byte unsigned bytes[];
      forever begin
        fifo.get(got);
        $cast(copy, got.clone());
        void'(copy.pack_bytes(bytes));
        void'(copy.unpack_bytes(bytes));
        void'(copy.compare(got));
        copy.record(null);
        seen++;
        probe($sformatf("scoreboard.%0d", seen));
      end
    endtask
  endclass

  class probe_adapter extends uvm_reg_adapter;
    `uvm_object_utils(probe_adapter)

    function new(string name = "probe_adapter");
      super.new(name);
    endfunction

    virtual function uvm_sequence_item reg2bus(const ref uvm_reg_bus_op rw);
      probe_item item = probe_item::type_id::create("bus");
      item.addr = rw.addr;
      item.data = rw.data;
      item.write = rw.kind == UVM_WRITE;
      hook("adapter.reg2bus");
      return item;
    endfunction

    virtual function void bus2reg(uvm_sequence_item bus_item, ref uvm_reg_bus_op rw);
      probe_item item;
      $cast(item, bus_item);
      rw.addr = item.addr;
      rw.data = item.data;
      rw.kind = item.write ? UVM_WRITE : UVM_READ;
      rw.status = UVM_IS_OK;
      hook("adapter.bus2reg");
    endfunction
  endclass

  class probe_reg_cb extends uvm_reg_cbs;
    `uvm_object_utils(probe_reg_cb)

    function new(string name = "probe_reg_cb");
      super.new(name);
    endfunction

    virtual task pre_write(uvm_reg_item rw);
      hook("reg_cb.pre_write");
    endtask

    virtual task post_write(uvm_reg_item rw);
      hook("reg_cb.post_write");
    endtask

    virtual task pre_read(uvm_reg_item rw);
      hook("reg_cb.pre_read");
    endtask

    virtual task post_read(uvm_reg_item rw);
      hook("reg_cb.post_read");
    endtask
  endclass

  class probe_reg extends uvm_reg;
    rand uvm_reg_field low, high;
    `uvm_object_utils(probe_reg)

    function new(string name = "probe_reg");
      super.new(name, 16, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
      low = uvm_reg_field::type_id::create("low");
      low.configure(this, 8, 0, "RW", 0, 8'h00, 1, 1, 1);
      high = uvm_reg_field::type_id::create("high");
      high.configure(this, 8, 8, "RW", 0, 8'h00, 1, 1, 1);
    endfunction
  endclass

  class probe_block extends uvm_reg_block;
    rand probe_reg r0, r1;
    `uvm_object_utils(probe_block)

    function new(string name = "probe_block");
      super.new(name, UVM_NO_COVERAGE);
    endfunction

    virtual function void build();
      default_map = create_map("map", 0, 2, UVM_LITTLE_ENDIAN, 0);
      r0 = probe_reg::type_id::create("r0");
      r0.configure(this);
      r0.build();
      r1 = probe_reg::type_id::create("r1");
      r1.configure(this);
      r1.build();
      default_map.add_reg(r0, 0, "RW");
      default_map.add_reg(r1, 2, "RW");
      lock_model();
    endfunction
  endclass

  class probe_env extends uvm_env;
    uvm_sequencer #(probe_item) sequencer;
    probe_driver driver;
    probe_scoreboard scoreboard;
    probe_block model;
    probe_adapter adapter;
    uvm_event go;
    uvm_barrier meet;
    `uvm_component_utils(probe_env)

    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
      int unsigned depth;
      probe("env.build.begin");
      if (!uvm_config_db #(int unsigned)::get(this, "", "depth", depth))
        `uvm_error("ENV", "no depth")
      sequencer = uvm_sequencer #(probe_item)::type_id::create("sequencer", this);
      driver = probe_driver::type_id::create("driver", this);
      scoreboard = probe_scoreboard::type_id::create("scoreboard", this);
      model = probe_block::type_id::create("model");
      model.build();
      adapter = probe_adapter::type_id::create("adapter");
      go = uvm_event_pool::get_global("probe_go");
      meet = new("meet", 3);
      probe("env.build.end");
    endfunction

    function void connect_phase(uvm_phase phase);
      probe_reg_cb cb = new("cb");
      driver.seq_item_port.connect(sequencer.seq_item_export);
      driver.ap.connect(scoreboard.fifo.analysis_export);
      model.default_map.set_sequencer(sequencer, adapter);
      model.default_map.set_auto_predict(1);
      uvm_reg_cb::add(model.r0, cb);
      probe("env.connect");
    endfunction

    function void end_of_elaboration_phase(uvm_phase phase);
      probe("env.end_of_elaboration");
    endfunction

    task waker(string name, int unsigned delay);
      $display("WAKE %s start t=%0t", name, $time);
      #0;
      $display("WAKE %s zero t=%0t", name, $time);
      go.wait_trigger();
      $display("WAKE %s event t=%0t", name, $time);
      #(delay);
      meet.wait_for();
      $display("WAKE %s barrier t=%0t", name, $time);
    endtask

    task run_phase(uvm_phase phase);
      phase.raise_objection(this, "wake");
      probe("env.run.begin");
      fork
        waker("a", 3);
        waker("b", 1);
        waker("c", 2);
      join_none
      #1;
      go.trigger();
      #5;
      probe("env.run.end");
      phase.drop_objection(this, "wake");
    endtask
  endclass

  class probe_test extends uvm_test;
    probe_env env;
    `uvm_component_utils(probe_test)

    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
      probe("test.build.begin");
      probe_item::type_id::set_type_override(probe_item2::get_type());
      uvm_config_db #(int unsigned)::set(this, "env", "depth", 3);
      env = probe_env::type_id::create("env", this);
      probe("test.build.end");
    endfunction

    task run_phase(uvm_phase phase);
      probe_seq seq;
      uvm_status_e status;
      uvm_reg_data_t value;
      phase.raise_objection(this, "test");
      probe("test.run.begin");
      seq = probe_seq::type_id::create("seq");
      if (!seq.randomize()) `uvm_error("TEST", "randomize failed")
      probe("test.randomized");
      seq.start(env.sequencer);
      probe("test.sequence_done");
      env.model.r0.write(status, 16'h1234);
      env.model.r1.high.write(status, 8'h56);
      env.model.r0.read(status, value);
      $display("UT: r0 %h status %s", value[15:0], status.name());
      env.model.r1.mirror(status, UVM_CHECK);
      if (!env.model.r0.predict(16'h00ab)) `uvm_error("TEST", "predict failed")
      $display("UT: r0 mirror %h", env.model.r0.get_mirrored_value());
      probe("test.registers_done");
      #10;
      phase.drop_objection(this, "test");
    endtask

    function void report_phase(uvm_phase phase);
      probe("test.report");
      $display("UT: scoreboard saw %0d", env.scoreboard.seen);
    endfunction
  endclass
endpackage

module compat_probe;
  import uvm_pkg::*;
  import compat_probe_pkg::*;

  initial begin
    probe("initial");
    run_test("probe_test");
  end
endmodule
