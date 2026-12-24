// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for RECORD-COUNTS, EVENT-CB-MODE, RELEVANT-LIMIT and
// PAYLOAD-SETTERS. Each line starting with "UT:" is one observation.

`include "uvm_macros.svh"

module read_base_controls;
  import uvm_pkg::*;

  // A recording database that writes no file.
  class quiet_recorder extends uvm_text_recorder;
    `uvm_object_utils(quiet_recorder)
    function new(string name = "quiet_recorder"); super.new(name); endfunction
    protected virtual function void do_open(uvm_tr_stream stream, time open_time,
                                            string type_name);
    endfunction
    protected virtual function void do_close(time close_time); endfunction
    protected virtual function void do_free(); endfunction
  endclass

  class quiet_stream extends uvm_tr_stream;
    `uvm_object_utils(quiet_stream)
    function new(string name = "quiet_stream"); super.new(name); endfunction
    protected virtual function uvm_recorder do_open_recorder(string name, time open_time,
                                                             string type_name);
      quiet_recorder r = new(name);
      return r;
    endfunction
  endclass

  class quiet_db extends uvm_tr_database;
    function new(string name = "quiet_db"); super.new(name); endfunction
    protected virtual function bit do_open_db(); return 1; endfunction
    protected virtual function bit do_close_db(); return 1; endfunction
    protected virtual function uvm_tr_stream do_open_stream(string name, string scope,
                                                            string type_name);
      quiet_stream s = new(name);
      return s;
    endfunction
    protected virtual function void do_establish_link(uvm_link_base link); endfunction
  endclass

  function automatic void counts();
    quiet_db db = new("db");
    uvm_tr_stream s, streams[$];
    uvm_recorder r, recorders[$];
    int unsigned got;
    void'(db.open_db());
    for (int n = 0; n < 5; n++) begin
      got = db.get_streams(streams);
      $display("UT: count %0d: streams returned %0d, in the queue %0d", n, got, streams.size());
      s = db.open_stream($sformatf("s%0d", n));
    end
    for (int n = 0; n < 4; n++) begin
      got = s.get_recorders(recorders);
      $display("UT: count %0d: recorders returned %0d, in the queue %0d", n, got,
               recorders.size());
      r = s.open_recorder($sformatf("r%0d", n));
    end
  endfunction

  class watcher extends uvm_event_callback#(int);
    string log;
    bit stop;
    watcher next_off;
    function new(string name); super.new(name); endfunction
    virtual function bit pre_trigger(uvm_event#(int) e, int data);
      log = {log, "<"};
      if (next_off != null) void'(next_off.callback_mode(0));
      return stop;
    endfunction
    virtual function void post_trigger(uvm_event#(int) e, int data); log = {log, ">"}; endfunction
  endclass

  function automatic void callbacks();
    uvm_event#(int) e = new("e");
    watcher a = new("a"), b = new("b");
    e.add_callback(a);
    e.add_callback(b);
    e.trigger(1);
    $display("UT: callbacks both on: a %s b %s, data %0d", a.log, b.log, e.get_trigger_data());
    a.log = ""; b.log = ""; void'(a.callback_mode(0));
    e.trigger(2);
    $display("UT: callbacks a off: a %s b %s, data %0d", a.log, b.log, e.get_trigger_data());
    a.log = ""; b.log = ""; a.stop = 1;
    e.trigger(3);
    $display("UT: callbacks a off and refusing: a %s b %s, data %0d", a.log, b.log,
             e.get_trigger_data());
    a.log = ""; b.log = ""; void'(a.callback_mode(1));
    e.trigger(4);
    $display("UT: callbacks a on and refusing: a %s b %s, data %0d", a.log, b.log,
             e.get_trigger_data());
    a.log = ""; b.log = ""; a.stop = 0; a.next_off = b;
    e.trigger(5);
    $display("UT: callbacks a turns b off: a %s b %s, data %0d", a.log, b.log,
             e.get_trigger_data());
  endfunction

  // Sets the message of the zero-time loop to an information message.
  class loop_catcher extends uvm_report_catcher;
    int seen;
    function new(string name = "loop_catcher"); super.new(name); endfunction
    virtual function action_e catch();
      if (get_id() != "SEQRELEVANTLOOP") return THROW;
      seen++;
      return CAUGHT;
    endfunction
  endclass
  loop_catcher loops;

  class item extends uvm_sequence_item;
    `uvm_object_utils(item)
    function new(string name = "item"); super.new(name); endfunction
  endclass

  // Never relevant until the loop error appears or the step ends.
  class late_sequence extends uvm_sequence#(item);
    int calls, limit_calls;
    bit relevant;
    function new(string name = "late_sequence"); super.new(name); endfunction
    virtual function bit is_relevant(); return relevant; endfunction
    virtual task wait_for_relevant();
      if (loops.seen) relevant = 1;
      if (!relevant) begin calls++; if (calls == limit_calls) begin #1; relevant = 1; end end
    endtask
    virtual task body();
      item i = new("i");
      start_item(i);
      finish_item(i);
    endtask
  endclass

  class quiet_driver extends uvm_driver#(item);
    `uvm_component_utils(quiet_driver)
    function new(string name, uvm_component parent); super.new(name, parent); endfunction
    virtual task run_phase(uvm_phase phase);
      forever begin seq_item_port.get_next_item(req); seq_item_port.item_done(); end
    endtask
  endclass

  class payload extends uvm_tlm_generic_payload;
    string order;
    bit [63:0] keep = '1;
    function new(string name = "payload"); super.new(name); endfunction
    virtual function void set_address(bit [63:0] addr);
      order = {order, " address"}; super.set_address(addr & keep);
    endfunction
    virtual function void set_command(uvm_tlm_command_e command);
      order = {order, " command"}; super.set_command(command);
    endfunction
    virtual function void set_data_length(int unsigned length);
      order = {order, " length"}; super.set_data_length(length);
    endfunction
    virtual function void set_dmi_allowed(bit dmi);
      order = {order, " dmi"}; super.set_dmi_allowed(dmi);
    endfunction
    virtual function void set_data(ref byte unsigned p []);
      order = {order, " data"}; super.set_data(p);
    endfunction
    virtual function void set_response_status(uvm_tlm_response_status_e status);
      order = {order, " response"}; super.set_response_status(status);
    endfunction
    virtual function void set_byte_enable_length(int unsigned length);
      order = {order, " enable_length"}; super.set_byte_enable_length(length);
    endfunction
    virtual function void set_byte_enable(ref byte unsigned p[]);
      order = {order, " enables"}; super.set_byte_enable(p);
    endfunction
    virtual function void set_streaming_width(int unsigned width);
      order = {order, " width"}; super.set_streaming_width(width);
    endfunction
    function string show();
      byte unsigned d[], e[];
      get_data(d);
      get_byte_enable(e);
      show = $sformatf("%0h %s, %0d data bytes", get_address(), m_command.name(),
                       get_data_length());
      foreach (d[i]) show = {show, $sformatf(" %h", d[i])};
      show = {show, $sformatf(", %s, %0d enables", m_response_status.name(),
                              get_byte_enable_length())};
      foreach (e[i]) show = {show, $sformatf(" %h", e[i])};
      show = {show, $sformatf(", width %0d, dmi %0d", get_streaming_width(), is_dmi_allowed())};
    endfunction
  endclass

  function automatic void payloads();
    payload from = new("from"), to;
    bit bits[];
    string names[3] = '{"empty", "longer arrays", "16-bit address"};
    byte unsigned data[] = '{8'h11, 8'h22, 8'h33};
    byte unsigned enables[] = '{8'hff, 8'h00};
    byte unsigned longer[];
    from.set_address(64'h1234_5678_9abc_def0);
    from.set_command(UVM_TLM_WRITE_COMMAND);
    from.set_data(data); from.set_data_length(3); from.set_dmi_allowed(1);
    from.set_response_status(UVM_TLM_OK_RESPONSE);
    from.set_byte_enable(enables); from.set_byte_enable_length(2);
    from.set_streaming_width(3);
    longer = new[5];
    foreach (longer[i]) longer[i] = 8'ha0 + i;
    for (int k = 0; k < 3; k++) begin
      to = new("to");
      if (k == 1) begin to.set_data(longer); to.set_byte_enable(longer); end
      if (k == 2) to.keep = 'hffff;
      to.order = "";
      void'(from.pack(bits));
      void'(to.unpack(bits));
      $display("UT: payload %s: setters%s", names[k], to.order);
      $display("UT: payload values %s", to.show());
    end
  endfunction

  class test extends uvm_test;
    `uvm_component_utils(test)
    uvm_sequencer#(item) sequencer;
    quiet_driver driver;
    function new(string name, uvm_component parent); super.new(name, parent); endfunction
    virtual function void build_phase(uvm_phase phase);
      sequencer = new("sequencer", this);
      driver = new("driver", this);
    endfunction
    virtual function void connect_phase(uvm_phase phase);
      driver.seq_item_port.connect(sequencer.seq_item_export);
    endfunction
    task relevance(int limit, int limit_calls);
      late_sequence s = new("s");
      time started = $time;
      sequencer.set_max_zero_time_wait_relevant_count(limit);
      loops.seen = 0;
      s.limit_calls = limit_calls;
      s.start(sequencer);
      $display("UT: relevance at time %0t, limit %0d, relevant after %0d: calls %0d, errors %0d",
               started, limit, limit_calls, s.calls, loops.seen);
    endtask
    virtual task run_phase(uvm_phase phase);
      phase.raise_objection(this);
      loops = new("loops");
      uvm_report_cb::add(null, loops);
      relevance(3, 0);
      #5;
      relevance(3, 0); #5;
      relevance(1, 0); #5;
      relevance(10, 0); #5;
      relevance(3, 3); #5;
      relevance(3, 4); #5;
      relevance(0, 0); #5;
      counts();
      callbacks();
      payloads();
      phase.drop_objection(this);
    endtask
  endclass

  initial run_test("test");
endmodule
