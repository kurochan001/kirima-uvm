// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0021 (CB-DELETE). Built without a define, the controls
// delete a callback from an object that never had callbacks, which needs the
// fix mode. Built with -DCB_DELETE_OFFICIAL, they first add another callback
// to that object, so that it has a queue. Both should print the same lines.

`include "uvm_macros.svh"

module cb_delete_controls;
  import uvm_pkg::*;

  class cb_t extends uvm_callback;
    function new(string name = "cb_t");
      super.new(name);
    endfunction
  endclass

  class owner extends uvm_object;
    `uvm_object_utils(owner)
    `uvm_register_cb(owner, cb_t)
    function new(string name = "owner");
      super.new(name);
    endfunction
  endclass

  class catcher extends uvm_report_catcher;
    string seen[$];
    function new(string name = "catcher");
      super.new(name);
    endfunction
    virtual function action_e catch();
      if (get_severity() == UVM_WARNING) begin
        seen.push_back({get_id(), ": ", get_message()});
        return CAUGHT;
      end
      return THROW;
    endfunction
  endclass

  function automatic int count(owner o);
    uvm_callback_iter #(owner, cb_t) it = new(o);
    int n = 0;
    for (cb_t c = it.first(); c != null; c = it.next()) n++;
    return n;
  endfunction

  initial begin
    automatic owner fresh = new("fresh"), used = new("used");
    automatic cb_t a = new("a"), b = new("b");
    automatic catcher c = new();

    uvm_report_cb::add(null, c);
`ifdef CB_DELETE_OFFICIAL
    uvm_callbacks #(owner, cb_t)::add(fresh, b);
`endif
    uvm_callbacks #(owner, cb_t)::delete(fresh, a);
    uvm_callbacks #(owner, cb_t)::add(used, a);
    $display("UT: used has %0d", count(used));
    uvm_callbacks #(owner, cb_t)::delete(used, a);
    $display("UT: used has %0d after delete", count(used));
    uvm_callbacks #(owner, cb_t)::delete(used, a);
    foreach (c.seen[i]) $display("UT: warning %s", c.seen[i]);
  end
endmodule
