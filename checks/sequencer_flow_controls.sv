// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patches 0063 (PUSH-SQR-DONE), 0064 (ARB-USER-ONE) and 0067
// (TRY-NEXT-RESET). A report catcher records and catches every error and
// fatal message. The controls send three items through a push sequencer
// and a push driver; count the calls of user_priority_arbitration with one
// and with two waiting sequences, and with FIFO arbitration; and kill a
// sequence after it wins the arbitration of try_next_item, then let another
// sequence send an item, which the driver asks for with try_next_item and,
// in a second run, with get_next_item.

`include "uvm_macros.svh"

module sequencer_flow_controls;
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

  function automatic string taken();
    string line = "";
    foreach (reports[i]) line = {line, " ", reports[i]};
    reports.delete();
    return line == "" ? " none" : line;
  endfunction

  class packet extends uvm_sequence_item;
    `uvm_object_utils(packet)
    int value;
    function new(string name = "packet");
      super.new(name);
    endfunction
  endclass

  class sender extends uvm_sequence #(packet);
    `uvm_object_utils(sender)
    int values[$];
    int sent;
    bit done, granted, release_send;
    bit wait_after_grant;
    function new(string name = "sender");
      super.new(name);
    endfunction
    task body();
      foreach (values[i]) begin
        packet t = new("t");
        t.value = values[i];
        start_item(t);
        granted = 1;
        if (wait_after_grant) wait (release_send);
        finish_item(t);
        sent++;
      end
      done = 1;
    endtask
  endclass

  class push_drv extends uvm_push_driver #(packet);
    `uvm_component_utils(push_drv)
    int seen[$];
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
    task put(packet item);
      seen.push_back(item.value);
      #1;
    endtask
  endclass

  class user_sqr extends uvm_sequencer #(packet);
    `uvm_component_utils(user_sqr)
    int calls, sizes[$];
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
    function int user_priority_arbitration(int avail_sequences[$]);
      calls++;
      sizes.push_back(avail_sequences.size());
      return avail_sequences[0];
    endfunction
  endclass

  class pull_drv extends uvm_driver #(packet);
    `uvm_component_utils(pull_drv)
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

  class t extends uvm_test;
    `uvm_component_utils(t)
    uvm_push_sequencer #(packet) psqr;
    push_drv pdrv;
    user_sqr usqr;
    pull_drv udrv;
    uvm_sequencer #(packet) tsqr;
    uvm_seq_item_pull_port #(packet) tport;
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
    function void build_phase(uvm_phase phase);
      catcher c = new();
      uvm_report_cb::add(null, c);
      psqr = new("psqr", this);
      pdrv = new("pdrv", this);
      usqr = new("usqr", this);
      udrv = new("udrv", this);
      tsqr = new("tsqr", this);
      tport = new("tport", this);
    endfunction
    function void connect_phase(uvm_phase phase);
      psqr.req_port.connect(pdrv.req_export);
      udrv.seq_item_port.connect(usqr.seq_item_export);
      tport.connect(tsqr.seq_item_export);
    endfunction

    task push_case();
      sender s = new("s");
      s.values = '{1, 2, 3};
      fork
        s.start(psqr);
      join_none
      #20;
      $write("UT: push: driver received");
      foreach (pdrv.seen[i]) $write(" %0d", pdrv.seen[i]);
      $display(", sent %0d, done %0d, reports%s", s.sent, s.done, taken());
      if (!s.done) s.kill();
    endtask

    task user_case(string name, uvm_sequencer_arb_mode mode, int count);
      sender s[$];
      usqr.set_arbitration(mode);
      usqr.calls = 0;
      usqr.sizes.delete();
      udrv.seen.delete();
      for (int i = 0; i < count; i++) begin
        sender x = new($sformatf("s%0d", i));
        x.values = '{10 * (i + 1), 10 * (i + 1) + 1};
        s.push_back(x);
      end
      foreach (s[i])
        fork
          automatic int k = i;
          s[k].start(usqr);
        join_none
      #20;
      $write("UT: %s: user_priority_arbitration calls %0d with sizes", name, usqr.calls);
      foreach (usqr.sizes[i]) $write(" %0d", usqr.sizes[i]);
      $write(", driver received");
      foreach (udrv.seen[i]) $write(" %0d", udrv.seen[i]);
      $display(", reports%s", taken());
    endtask

    task try_case(bit use_get);
      sender victim = new("victim");
      sender peer = new("peer");
      packet got;
      string next = use_get ? "get_next_item" : "try_next_item";
      victim.values = '{5};
      victim.wait_after_grant = 1;
      fork
        victim.start(tsqr);
        begin
          #1;
          tport.try_next_item(got);
        end
        begin
          wait (victim.granted);
          victim.kill();
        end
      join_none
      #5;
      $display("UT: try_next_item after the kill: item %0s, reports%s",
               got == null ? "null" : "returned", taken());
      peer.values = '{22};
      got = null;
      fork
        peer.start(tsqr);
      join_none
      #1;
      fork
        begin
          fork
            begin
              if (use_get) tport.get_next_item(got);
              else tport.try_next_item(got);
            end
            #5;
          join_any
          disable fork;
        end
      join
      $display("UT: then %s for the next sequence: item %0s value %0d, reports%s", next,
               got == null ? "null" : "returned", got == null ? 0 : got.value, taken());
      if (got != null) tport.item_done();
      #2;
      $display("UT: the next sequence done %0d", peer.done);
      if (!peer.done) peer.kill();
      tsqr.stop_sequences();
    endtask

    task run_phase(uvm_phase phase);
      phase.raise_objection(this);
      push_case();
      user_case("user mode, one sequence", UVM_SEQ_ARB_USER, 1);
      user_case("user mode, two sequences", UVM_SEQ_ARB_USER, 2);
      user_case("FIFO mode, one sequence", UVM_SEQ_ARB_FIFO, 1);
      try_case(0);
      try_case(1);
      phase.drop_objection(this);
    endtask
  endclass

  initial run_test("t");
endmodule
