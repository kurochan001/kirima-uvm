// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0015 (SQR-IF-DEFAULT). Built without a define, the
// controls use uvm_sqr_if_base with no parameters, which needs the fix mode
// to be the sequence-item interface. Built with -DSQR_IF_OFFICIAL, they give
// uvm_sequence_item as T1. Both should print the same lines.

`include "uvm_macros.svh"

module sqr_if_default_controls;
  import uvm_pkg::*;

`ifdef SQR_IF_OFFICIAL
  typedef uvm_sqr_if_base #(uvm_sequence_item) default_if;
`else
  typedef uvm_sqr_if_base default_if;
`endif
  typedef uvm_sqr_if_base #(uvm_sequence_item, uvm_sequence_item) item_if;

  class provider extends default_if;
    uvm_sequence_item items[$];
    virtual task get_next_item(output uvm_sequence_item t);
      t = items.pop_front();
    endtask
    virtual function bit has_do_available();
      return items.size() != 0;
    endfunction
  endclass

  initial begin
    automatic provider p = new();
    automatic item_if view = p;
    automatic uvm_sequence_item got;
    automatic uvm_sequence_item first = new("first");

    p.items.push_back(first);
    $display("UT: type %s", $typename(default_if));
    $display("UT: item view %0d available %0d", view != null, view.has_do_available());
    view.get_next_item(got);
    $display("UT: got the first %0d, available %0d", got == first, view.has_do_available());
  end
endmodule
