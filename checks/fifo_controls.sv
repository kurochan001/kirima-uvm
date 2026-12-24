// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0004 (FIFO). A two-entry, 8-bit uvm_reg_fifo at address
// 0 is accessed through a driver that models the DUT FIFO, with automatic
// prediction. Existing code calls build after new, as the official release
// requires, so both libraries reach every step. Each step prints the DUT
// queue, the abstract FIFO, the status and the errors caught since the last
// step, by message ID.

`include "uvm_macros.svh"

module fifo_controls;
  import uvm_pkg::*;

  class packet extends uvm_sequence_item;
    `uvm_object_utils(packet)
    uvm_access_e kind;
    uvm_reg_data_t data;
    function new(string name = "packet");
      super.new(name);
    endfunction
  endclass

  class adapter extends uvm_reg_adapter;
    `uvm_object_utils(adapter)
    function new(string name = "adapter");
      super.new(name);
    endfunction
    virtual function uvm_sequence_item reg2bus(const ref uvm_reg_bus_op rw);
      packet p = packet::type_id::create("p");
      p.kind = rw.kind;
      p.data = rw.data;
      return p;
    endfunction
    virtual function void bus2reg(uvm_sequence_item bus_item, ref uvm_reg_bus_op rw);
      packet p;
      void'($cast(p, bus_item));
      rw.kind = p.kind;
      rw.data = p.data;
      rw.status = UVM_IS_OK;
    endfunction
  endclass

  class driver extends uvm_driver #(packet);
    `uvm_component_utils(driver)
    uvm_reg_data_t words[$];
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
    task run_phase(uvm_phase phase);
      forever begin
        seq_item_port.get_next_item(req);
        #1;
        if (req.kind == UVM_WRITE) words.push_back(req.data);
        else req.data = words.size() > 0 ? words.pop_front() : 'hee;
        seq_item_port.item_done();
      end
    endtask
  endclass

  class catcher extends uvm_report_catcher;
    string caught;
    virtual function action_e catch();
      if (get_severity() inside {UVM_WARNING, UVM_ERROR}) begin
        if (caught != "") caught = {caught, ","};
        caught = {caught, get_id()};
        return CAUGHT;
      end
      return THROW;
    endfunction
  endclass

  class block extends uvm_reg_block;
    `uvm_object_utils(block)
    function new(string name = "block");
      super.new(name, UVM_NO_COVERAGE);
    endfunction
  endclass

  class test extends uvm_test;
    `uvm_component_utils(test)
    block model;
    uvm_reg_fifo chosen;
    uvm_reg_map map;
    uvm_sequencer #(packet) sequencer;
    driver bus;
    catcher reports;
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction

    function string queue(uvm_reg_data_t q[$]);
      string s = "[";
      foreach (q[i]) begin
        if (i > 0) s = {s, " "};
        s = {s, $sformatf("%h", q[i][7:0])};
      end
      return {s, "]"};
    endfunction

    function void show(string step, uvm_status_e status);
      string result = "not_ok";
      if (status == UVM_IS_OK) result = "ok";
      $display("UT: %s status %s dut %s abstract %s reports [%s]", step, result,
               queue(bus.words), queue(chosen.fifo), reports.caught);
      reports.caught = "";
    endfunction

    function void build_phase(uvm_phase phase);
      uvm_reg_field fields[$];
      model = block::type_id::create("model");
      model.configure();
      chosen = new("chosen", 2, 8, UVM_NO_COVERAGE);
      chosen.configure(model);
      chosen.get_fields(fields);
      $display("UT: fields after new %0d", fields.size());
      chosen.build();
      fields.delete();
      chosen.get_fields(fields);
      $display("UT: fields after build %0d", fields.size());
      map = model.create_map("map", 0, 1, UVM_LITTLE_ENDIAN);
      map.add_reg(chosen, 0);
      model.lock_model();
      sequencer = new("sequencer", this);
      bus = driver::type_id::create("bus", this);
      reports = new();
      uvm_report_cb::add(null, reports);
    endfunction

    function void connect_phase(uvm_phase phase);
      bus.seq_item_port.connect(sequencer.seq_item_export);
      map.set_sequencer(sequencer, adapter::type_id::create("adapter"));
      map.set_auto_predict(1);
    endfunction

    task run_phase(uvm_phase phase);
      uvm_status_e status;
      uvm_status_e waited;
      uvm_reg_data_t value;
      phase.raise_objection(this);
      chosen.set_compare(UVM_CHECK);
      chosen.write(status, 'h11);
      show("write 11", status);
      chosen.write(status, 'h22);
      show("write 22", status);
      chosen.write(status, 'h33);
      show("write 33 to full", status);
      chosen.read(status, value);
      show($sformatf("read %h", value[7:0]), status);
      chosen.mirror(status, UVM_CHECK);
      show("mirror matching", status);
      chosen.read(status, value);
      show($sformatf("read empty %h", value[7:0]), status);
      chosen.set('h44);
      show("set 44", UVM_IS_OK);
      chosen.update(status);
      show("update", status);
      chosen.write(status, 'h55);
      show("write 55", status);
      bus.words[0] = 'h99;
      chosen.mirror(status, UVM_CHECK);
      show("mirror mismatching", status);
      value = chosen.get_mirrored_value();
      $display("UT: mirrored value %h", value[7:0]);
      chosen.read(status, value);
      show($sformatf("read %h", value[7:0]), status);
      chosen.set('h33);
      chosen.write(status, 'h66);
      show("set 33, then write 66 before update", status);
      chosen.update(status);
      show("update", status);
      chosen.read(status, value);
      show($sformatf("read %h", value[7:0]), status);
      // The second write waits for the register's lock while a third process
      // calls set. The set is the third process's own and goes to the
      // abstract FIFO; the waiting write then finds an update pending.
      fork
        chosen.write(status, 'h11);
        begin
          #0;
          chosen.write(waited, 'h22);
        end
        begin
          #0;
          #0;
          chosen.set('h77);
        end
      join
      show("write 11, then write 22 waits while set 77", waited);
      phase.drop_objection(this);
    endtask
  endclass

  initial run_test("test");
endmodule
