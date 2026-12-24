// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0016 (TYPE-ID). Built without a define, the controls use
// the type_id of uvm_transaction, uvm_report_server, uvm_subscriber and
// uvm_sequence, which needs the fix mode. Built with -DTYPE_ID_OFFICIAL, they
// name the same registry specializations directly. Both should print the
// same lines.

`include "uvm_macros.svh"

module type_id_controls;
  import uvm_pkg::*;

  typedef uvm_subscriber #(int) int_subscriber;
  typedef uvm_sequence #(uvm_sequence_item, uvm_sequence_item) item_sequence;

`ifdef TYPE_ID_OFFICIAL
  typedef uvm_abstract_object_registry #(uvm_transaction, "uvm_transaction") transaction_id;
  typedef uvm_abstract_object_registry #(uvm_report_server, "uvm_report_server") server_id;
  typedef uvm_abstract_component_registry #(int_subscriber) subscriber_id;
  typedef uvm_abstract_object_registry #(item_sequence) sequence_id;
`else
  typedef uvm_transaction::type_id transaction_id;
  typedef uvm_report_server::type_id server_id;
  typedef int_subscriber::type_id subscriber_id;
  typedef item_sequence::type_id sequence_id;
`endif

  class transaction extends uvm_transaction;
    `uvm_object_utils(transaction)
    function new(string name = "transaction");
      super.new(name);
    endfunction
  endclass

  class server extends uvm_default_report_server;
    `uvm_object_utils(server)
    function new(string name = "server");
      super.new(name);
    endfunction
  endclass

  class subscriber extends int_subscriber;
    `uvm_component_utils(subscriber)
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
    virtual function void write(int t);
    endfunction
  endclass

  class sequence_ extends item_sequence;
    `uvm_object_utils(sequence_)
    function new(string name = "sequence_");
      super.new(name);
    endfunction
  endclass

  initial begin
    automatic uvm_transaction t;
    automatic uvm_report_server s;
    automatic int_subscriber c;
    automatic item_sequence q;

    $display("UT: names %s %s [%s] [%s]", transaction_id::type_name(), server_id::type_name(),
             subscriber_id::type_name(), sequence_id::type_name());
    transaction_id::set_type_override(transaction::get_type());
    server_id::set_type_override(server::get_type());
    subscriber_id::set_type_override(subscriber::get_type());
    sequence_id::set_type_override(sequence_::get_type());
    t = transaction_id::create("t");
    s = server_id::create("s");
    c = subscriber_id::create("c", null);
    q = sequence_id::create("q");
    $display("UT: created %s %s %s %s", t.get_type_name(), s.get_type_name(), c.get_type_name(),
             q.get_type_name());
  end
endmodule
