// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patches 0056 (START-ITEM-ERROR), 0057 (FINISH-ITEM-CHECK)
// and 0058 (FINISH-ITEM-CALLS). A report catcher records the severity and id
// of every error and fatal message and catches them, so that the run goes
// on. Without a define, a sequence on the first sequencer calls start_item
// with a null item and with a sequence, then sends two items to its own
// sequencer and one to a second sequencer. Its overrides of send_request and
// wait_for_item_done count the calls and record the transaction ids, and
// the drivers record what they received. The official release stops at a
// null handle in the other cases, so each runs alone: +FINISH_NULL and
// +FINISH_SEQ call finish_item with a null item and with a sequence, and
// +LONE starts a sequence without a sequencer that calls start_item and
// finish_item with an item.

`include "uvm_macros.svh"

module seq_item_controls;
  import uvm_pkg::*;

  string reports[$];

  class catcher extends uvm_report_catcher;
    function new(string name = "catcher");
      super.new(name);
    endfunction
    virtual function action_e catch();
      if (get_severity() == UVM_ERROR || get_severity() == UVM_FATAL) begin
        reports.push_back({get_severity() == UVM_ERROR ? "error " : "fatal ", get_id()});
        return CAUGHT;
      end
      return THROW;
    endfunction
  endclass

  function automatic void show(string step);
    string line = "";
    foreach (reports[i]) line = {line, (i == 0) ? "" : ", ", reports[i]};
    if (line == "") line = "nothing";
    $display("UT: %s: %s", step, line);
    reports.delete();
  endfunction

  class packet extends uvm_sequence_item;
    `uvm_object_utils(packet)
    int value;
    function new(string name = "packet");
      super.new(name);
    endfunction
  endclass

  class child extends uvm_sequence #(packet);
    `uvm_object_utils(child)
    function new(string name = "child");
      super.new(name);
    endfunction
  endclass

  class drv extends uvm_driver #(packet);
    `uvm_component_utils(drv)
    int seen[$];
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
    task run_phase(uvm_phase phase);
      forever begin
        seq_item_port.get_next_item(req);
        seen.push_back(req.value);
        #1;
        seq_item_port.item_done();
      end
    endtask
  endclass

  class lone extends uvm_sequence #(packet);
    `uvm_object_utils(lone)
    int mid_calls;
    bit start_returned, finish_returned;
    function new(string name = "lone");
      super.new(name);
    endfunction
    function void mid_do(uvm_sequence_item this_item);
      mid_calls++;
    endfunction
    task body();
      packet p = new("p");
      start_item(p);
      start_returned = 1;
      finish_item(p);
      finish_returned = 1;
    endtask
  endclass

  class main extends uvm_sequence #(packet);
    `uvm_object_utils(main)
    uvm_sequencer #(packet) other;
    int mid_calls, send_calls, wait_calls, wait_ids[$];
    bit rerandomize_seen;
    function new(string name = "main");
      super.new(name);
    endfunction
    function void mid_do(uvm_sequence_item this_item);
      mid_calls++;
    endfunction
    function void send_request(uvm_sequence_item request, bit rerandomize = 0);
      send_calls++;
      rerandomize_seen |= rerandomize;
      super.send_request(request, rerandomize);
    endfunction
    task wait_for_item_done(int transaction_id = -1);
      wait_calls++;
      wait_ids.push_back(transaction_id);
      super.wait_for_item_done(transaction_id);
    endtask
    task body();
      packet p;
      child c = new("c");
      if ($test$plusargs("FINISH_NULL")) begin
        finish_item(null);
        show("finish_item with null");
        $display("UT: mid_do calls %0d", mid_calls);
        return;
      end
      if ($test$plusargs("FINISH_SEQ")) begin
        finish_item(c);
        show("finish_item with a sequence");
        $display("UT: mid_do calls %0d", mid_calls);
        return;
      end
      start_item(null);
      show("start_item with null");
      start_item(c);
      show("start_item with a sequence");
      for (int i = 0; i < 2; i++) begin
        p = new("p");
        p.value = 10 + i;
        start_item(p);
        finish_item(p);
      end
      p = new("p");
      p.value = 20;
      start_item(p, -1, other);
      finish_item(p);
      show("normal items");
      $display("UT: own sequencer and other: mid_do %0d send_request %0d rerandomize %0d",
               mid_calls, send_calls, rerandomize_seen);
      $write("UT: wait_for_item_done %0d ids", wait_calls);
      foreach (wait_ids[i]) $write(" %0d", wait_ids[i]);
      $display("");
    endtask
  endclass

  class t extends uvm_test;
    `uvm_component_utils(t)
    uvm_sequencer #(packet) s1, s2;
    drv d1, d2;
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
    function void build_phase(uvm_phase phase);
      catcher c = new();
      uvm_report_cb::add(null, c);
      s1 = new("s1", this);
      s2 = new("s2", this);
      d1 = new("d1", this);
      d2 = new("d2", this);
    endfunction
    function void connect_phase(uvm_phase phase);
      d1.seq_item_port.connect(s1.seq_item_export);
      d2.seq_item_port.connect(s2.seq_item_export);
    endfunction
    task run_phase(uvm_phase phase);
      main m = new("m");
      lone l = new("l");
      phase.raise_objection(this);
      if ($test$plusargs("LONE")) begin
        l.start(null);
        show("sequence without a sequencer");
        $display("UT: start returned %0d finish returned %0d mid_do %0d",
                 l.start_returned, l.finish_returned, l.mid_calls);
        phase.drop_objection(this);
        return;
      end
      m.other = s2;
      m.start(s1);
      $write("UT: first driver received");
      foreach (d1.seen[i]) $write(" %0d", d1.seen[i]);
      $write(", second driver received");
      foreach (d2.seen[i]) $write(" %0d", d2.seen[i]);
      $display("");
      phase.drop_objection(this);
    endtask
  endclass

  initial run_test("t");
endmodule
