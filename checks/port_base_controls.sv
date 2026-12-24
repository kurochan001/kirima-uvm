// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0039 (PORT-BASE). Part one prints get_type_name of a
// port, an export and an implementation of a class derived directly from
// uvm_port_base, and of a TLM export. Part two connects ports to a remote
// implementation without a check_connection_relationships setting, with 0
// and with 1, and counts the connection warnings that the report server
// counts; a disabled check gives the warning no action. Part three connects an
// export to two implementations and calls put after set_default_index(1)
// and set_default_index(0).
`include "uvm_macros.svh"
module port_base_controls;
  import uvm_pkg::*;
  class plain_port extends uvm_port_base #(uvm_tlm_if_base #(int, int));
    function new(string name, uvm_component parent, uvm_port_type_e kind);
      super.new(name, parent, kind);
    endfunction
  endclass
  class sink extends uvm_component;
    uvm_blocking_put_imp #(int, sink) imp;
    int calls;
    function new(string name, uvm_component parent);
      super.new(name, parent);
      imp = new("imp", this);
    endfunction
    task put(int value);
      calls++;
    endtask
  endclass
  class holder extends uvm_component;
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
  endclass
  class t extends uvm_test;
    `uvm_component_utils(t)
    sink left, right, remote_sink;
    holder branch;
    uvm_blocking_put_export #(int) bridge;
    uvm_blocking_put_port #(int) unset, off, on;
    plain_port a_port, an_export, an_imp;
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
    function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      left = new("left", this);
      right = new("right", this);
      branch = new("branch", this);
      remote_sink = new("remote_sink", branch);
      bridge = new("bridge", this, 1, 2);
      a_port = new("a_port", this, UVM_PORT);
      an_export = new("an_export", this, UVM_EXPORT);
      an_imp = new("an_imp", this, UVM_IMPLEMENTATION);
      uvm_config_int::set(this, "off", "check_connection_relationships", 0);
      uvm_config_int::set(this, "on", "check_connection_relationships", 1);
      unset = new("unset", this, 0);
      off = new("off", this, 0);
      on = new("on", this, 0);
    endfunction
    function int warnings();
      return uvm_report_server::get_server().get_id_count("Connection Warning");
    endfunction
    function void connect_phase(uvm_phase phase);
      int counted;
      $display("UT: names %s %s %s tlm_export %s", a_port.get_type_name(),
               an_export.get_type_name(), an_imp.get_type_name(), bridge.get_type_name());
      counted = warnings(); unset.connect(remote_sink.imp);
      $display("UT: check unset warnings %0d", warnings() - counted);
      counted = warnings(); off.connect(remote_sink.imp);
      $display("UT: check zero warnings %0d", warnings() - counted);
      counted = warnings(); on.connect(remote_sink.imp);
      $display("UT: check one warnings %0d", warnings() - counted);
      bridge.connect(left.imp);
      bridge.connect(right.imp);
    endfunction
    task run_phase(uvm_phase phase);
      uvm_port_base #(uvm_tlm_if_base #(int, int)) second;
      phase.raise_objection(this);
      second = bridge.get_if(1);
      bridge.put(1);
      $display("UT: index0 left %0d right %0d", left.calls, right.calls);
      bridge.set_default_index(1);
      bridge.put(2);
      $display("UT: index1 second_used %0d", (second == left.imp) ? left.calls == 2 : right.calls == 1);
      bridge.set_default_index(0);
      bridge.put(3);
      $display("UT: back_to_index0 left %0d right %0d", left.calls, right.calls);
      phase.drop_objection(this);
    endtask
  endclass
  initial run_test("t");
endmodule
