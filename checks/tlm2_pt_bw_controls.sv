// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0054 (TLM2-PT-BW). Two nonblocking initiators reach
// their targets through passthrough initiator sockets: the first through
// one shell, the second through an inner shell inside an outer one. A
// report catcher counts the connection errors, so that the run goes on. In
// the run phase each initiator sends one request forward, and each target,
// if its backward port reaches an implementation, sends one response back.
// The controls print the components that reported connection errors and,
// for each path, the forward calls, the number of implementations the
// backward port of the target reaches and the backward calls.

`include "uvm_macros.svh"

module tlm2_pt_bw_controls;
  import uvm_pkg::*;

  class catcher extends uvm_report_catcher;
    string names[$];
    function new(string name = "catcher");
      super.new(name);
    endfunction
    virtual function action_e catch();
      if (get_id() == "Connection Error") begin
        names.push_back(get_client().get_full_name());
        return CAUGHT;
      end
      return THROW;
    endfunction
  endclass

  class init extends uvm_component;
    uvm_tlm_nb_initiator_socket #(init) socket;
    int bw_calls;
    function new(string name, uvm_component parent);
      super.new(name, parent);
      socket = new("socket", this, this);
    endfunction
    function uvm_tlm_sync_e nb_transport_bw(uvm_tlm_generic_payload t, ref uvm_tlm_phase_e p,
                                            input uvm_tlm_time delay);
      bw_calls++;
      p = END_RESP;
      return UVM_TLM_COMPLETED;
    endfunction
  endclass

  class targ extends uvm_component;
    uvm_tlm_nb_target_socket #(targ) socket;
    int fw_calls;
    function new(string name, uvm_component parent);
      super.new(name, parent);
      socket = new("socket", this, this);
    endfunction
    function uvm_tlm_sync_e nb_transport_fw(uvm_tlm_generic_payload t, ref uvm_tlm_phase_e p,
                                            input uvm_tlm_time delay);
      fw_calls++;
      return UVM_TLM_ACCEPTED;
    endfunction
  endclass

  class shell extends uvm_component;
    uvm_tlm_nb_passthrough_initiator_socket #() socket;
    function new(string name, uvm_component parent);
      super.new(name, parent);
      socket = new("socket", this);
    endfunction
  endclass

  class t extends uvm_test;
    `uvm_component_utils(t)
    catcher c;
    shell single, outer, inner;
    init i1, i2;
    targ t1, t2;
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
    function void build_phase(uvm_phase phase);
      c = new();
      uvm_report_cb::add(null, c);
      single = new("single", this);
      i1 = new("i1", single);
      t1 = new("t1", this);
      outer = new("outer", this);
      inner = new("inner", outer);
      i2 = new("i2", inner);
      t2 = new("t2", this);
    endfunction
    function void connect_phase(uvm_phase phase);
      i1.socket.connect(single.socket);
      single.socket.connect(t1.socket);
      i2.socket.connect(inner.socket);
      inner.socket.connect(outer.socket);
      outer.socket.connect(t2.socket);
    endfunction
    function void send(string label, init i, targ tg);
      uvm_tlm_generic_payload payload = new("payload");
      uvm_tlm_time delay = new("delay", 1.0e-9);
      uvm_tlm_phase_e ph = BEGIN_REQ;
      void'(i.socket.nb_transport_fw(payload, ph, delay));
      if (tg.socket.bw_port.size() > 0) begin
        ph = BEGIN_RESP;
        void'(tg.socket.nb_transport_bw(payload, ph, delay));
      end
      $display("UT: %s forward calls %0d backward reaches %0d backward calls %0d", label,
               tg.fw_calls, tg.socket.bw_port.size(), i.bw_calls);
    endfunction
    task run_phase(uvm_phase phase);
      string line = "";
      phase.raise_objection(this);
      foreach (c.names[k]) line = {line, " ", c.names[k]};
      if (line == "") line = " none";
      $display("UT: connection errors from%s", line);
      send("one shell", i1, t1);
      send("nested shells", i2, t2);
      phase.drop_objection(this);
    endtask
  endclass

  initial run_test("t");
endmodule
