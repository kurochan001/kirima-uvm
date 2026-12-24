// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for REG-ITEM-INDEX and TLM-BUS2REG-BYTES. Each line starting
// with "UT:" is one observation. A report catcher counts and catches the
// warnings and errors of each case, so the run goes on.

module ral_item_controls;
  import uvm_pkg::*;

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

  counter c;

  function automatic string values(uvm_reg_item item);
    values = $sformatf("size %0d:", item.get_value_size());
    for (int i = 0; i < item.get_value_size(); i++)
      values = {values, $sformatf(" %0h", item.get_value(i))};
  endfunction

  // REG-ITEM-INDEX: indices inside and outside the values.
  function automatic void items();
    uvm_reg_item item = new("item");
    uvm_reg_data_t got, array[];
    $display("UT: item default %s, reports %s", values(item), c.take());
    item.set_value('h11);
    item.set_value('h22, 1);
    got = item.get_value(1);
    $display("UT: item index 1 of one value: read %0h, %s, reports %s", got, values(item),
             c.take());
    item.set_value_size(3);
    item.set_value('h33, 2);
    got = item.get_value(2);
    $display("UT: item three values: read %0h, %s, reports %s", got, values(item), c.take());
    array = '{'h44, 'h55};
    item.set_value_array(array);
    item.set_value('h66, 5);
    got = item.get_value(5);
    $display("UT: item after an array of two: read %0h, %s, reports %s", got, values(item),
             c.take());
    item.set_value_size(0);
    item.set_value('h77, 0);
    got = item.get_value(0);
    $display("UT: item empty: read %0h, %s, reports %s", got, values(item), c.take());
  endfunction

  // TLM-BUS2REG-BYTES: converted lanes of payloads.
  function automatic string lanes(uvm_reg_bus_op op);
    lanes = "";
    for (int i = 7; i >= 0; i--) lanes = {lanes, op.byte_en[i] ? "1" : "0"};
    lanes = $sformatf("%s data %0h", lanes, op.data);
  endfunction
  function automatic void convert(string label, int length, byte unsigned enables[],
                                  int enable_length);
    uvm_reg_tlm_adapter adapter = new("adapter");
    uvm_tlm_gp gp = new("gp");
    uvm_reg_bus_op op;
    byte unsigned data[] = '{8'h11, 8'h22, 8'h33, 8'h44, 8'h55, 8'h66};
    gp.set_write();
    gp.set_address('h40);
    gp.set_data(data);
    gp.set_data_length(length);
    gp.set_streaming_width(length);
    gp.set_byte_enable(enables);
    gp.set_byte_enable_length(enable_length);
    gp.set_response_status(UVM_TLM_OK_RESPONSE);
    op.byte_en = '1;
    op.data = '1;
    adapter.bus2reg(gp, op);
    $display("UT: bus2reg %s: kind %s addr %0h lanes %s, reports %s", label, op.kind.name(),
             op.addr, lanes(op), c.take());
  endfunction
  function automatic void round_trip();
    uvm_reg_tlm_adapter adapter = new("adapter");
    uvm_reg_bus_op op, back;
    uvm_sequence_item item;
    op.kind = UVM_WRITE;
    op.addr = 'h80;
    op.data = 'h0a0b0c;
    op.n_bits = 24;
    op.byte_en = 'b101;
    item = adapter.reg2bus(op);
    back.byte_en = '1;
    back.data = '1;
    adapter.bus2reg(item, back);
    $display("UT: round trip 24 bits enables 101: lanes %s, reports %s", lanes(back), c.take());
  endfunction

  initial begin
    byte unsigned none[], all4[], alt2[], three[], zeros[];
    all4 = '{8'hff, 8'hff, 8'hff, 8'hff};
    alt2 = '{8'h00, 8'hff};
    three = '{8'hff, 8'h00, 8'h00};
    zeros = '{8'h00, 8'h00, 8'h00, 8'h00};
    c = new();
    uvm_report_cb::add(null, c);
    items();
    convert("length 4, no enables", 4, none, 0);
    convert("length 4, four enabled", 4, all4, 4);
    convert("length 3, four enabled", 3, all4, 4);
    convert("length 6, pattern 0 1", 6, alt2, 2);
    convert("length 6, pattern 1 0 0", 6, three, 3);
    convert("length 4, length 2 of four zeros", 4, zeros, 2);
    convert("length 4, length 6 of four enabled", 4, all4, 6);
    round_trip();
    $finish;
  end
endmodule
