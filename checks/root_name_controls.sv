// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0018 (ROOT-NAME). The controls print an object, a
// component and a sequence item that has a sequencer, each as the first
// object. Built with -DROOT_NAME_OFFICIAL they first call
// set_root_enabled(1), which the fix mode makes the default. Both should
// print the same lines.

`include "uvm_macros.svh"

module root_name_controls;
  import uvm_pkg::*;

  class item extends uvm_sequence_item;
    `uvm_object_utils(item)
    int value = 7;
    function new(string name = "item");
      super.new(name);
    endfunction
    virtual function void do_print(uvm_printer printer);
      printer.print_field_int("value", value, 32);
    endfunction
  endclass

  class seq_t extends uvm_sequence #(item);
    `uvm_object_utils(seq_t)
    function new(string name = "seq_t");
      super.new(name);
    endfunction
  endclass

  class comp extends uvm_component;
    `uvm_component_utils(comp)
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
  endclass

  initial begin
    automatic uvm_line_printer p = new("p");
    automatic comp top = new("top", null);
    automatic comp child = new("child", top);
    automatic uvm_sequencer #(item) seqr = new("seqr", top);
    automatic seq_t seq = new("seq");
    automatic item plain = new("plain");
    automatic item routed = new("routed");

    p.set_id_enabled(0);
`ifdef ROOT_NAME_OFFICIAL
    p.set_root_enabled(1);
`endif
    seq.set_sequencer(seqr);
    routed.set_item_context(seq, seqr);
    $display("UT: root enabled %0d", p.get_root_enabled());
    $display("UT: %s", plain.sprint(p));
    $display("UT: %s", child.sprint(p));
    $display("UT: %s", routed.sprint(p));
    p.set_root_enabled(0);
    $display("UT: disabled %s", routed.sprint(p));
  end
endmodule
