// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Patch 0121: the implementations behind ports in the order of get_if. The
// output must be the same with the library before and after the patch.
module port_list_controls;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  class subscriber extends uvm_subscriber #(int);
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
    virtual function void write(int t);
      $display("UT: %s gets %0d", get_full_name(), t);
    endfunction
  endclass

  // An export in between, connected to some subscribers.
  class group extends uvm_component;
    uvm_analysis_export #(int) in;
    subscriber subs[$];
    int count;
    function new(string name, uvm_component parent, int count);
      super.new(name, parent);
      this.count = count;
    endfunction
    virtual function void build_phase(uvm_phase phase);
      in = new("in", this);
      // The names are not created in alphabetical order.
      for (int i = count; i > 0; i--) begin
        automatic subscriber sub = new($sformatf("s%0d", i * 7 % 11), this);
        subs.push_back(sub);
      end
    endfunction
    virtual function void connect_phase(uvm_phase phase);
      foreach (subs[i]) in.connect(subs[i].analysis_export);
    endfunction
  endclass

  class test extends uvm_test;
    `uvm_component_utils(test)
    uvm_analysis_port #(int) none, one, many;
    group groups[3];
    subscriber direct;
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
    virtual function void build_phase(uvm_phase phase);
      none = new("none", this);
      one = new("one", this);
      many = new("many", this);
      direct = new("direct", this);
      foreach (groups[i]) groups[i] = new($sformatf("g%0d", 2 - i), this, i * 2 + 1);
    endfunction
    virtual function void connect_phase(uvm_phase phase);
      one.connect(direct.analysis_export);
      foreach (groups[i]) many.connect(groups[i].in);
      many.connect(direct.analysis_export);
      show("before the bindings are resolved", many);
    endfunction
    function void show(string when_, uvm_port_base #(uvm_tlm_if_base #(int, int)) port);
      $display("UT: %s: %s has %0d", when_, port.get_name(), port.size());
      for (int i = -1; i <= port.size(); i++) begin
        uvm_port_base #(uvm_tlm_if_base #(int, int)) imp = port.get_if(i);
        $display("UT:   %0d %s", i, imp == null ? "null" : imp.get_full_name());
      end
    endfunction
    virtual task run_phase(uvm_phase phase);
      phase.raise_objection(this);
      show("resolved", none);
      show("resolved", one);
      show("resolved", many);
      show("resolved", groups[2].in);
      show("resolved", direct.analysis_export);
      many.write(1);
      many.resolve_bindings();
      show("resolved twice", many);
      many.write(2);
      one.write(3);
      none.write(4);
      phase.drop_objection(this);
    endtask
  endclass

  initial run_test("test");
endmodule
