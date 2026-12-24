// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0030 (FIELD-OP). The controls ask a uvm_field_op for its
// operation name and user hook bit before set, after set, after
// disable_user_hook, after flush and after a second set. A catcher turns each
// UVM/FIELD_OP error into a line with its id.
`include "uvm_macros.svh"
module field_op_controls;
  import uvm_pkg::*;
  class op_catcher extends uvm_report_catcher;
    function new();
      super.new("op_catcher");
    endfunction
    virtual function action_e catch();
      if (get_severity() == UVM_ERROR) begin
        $display("UT: error %s", get_id());
        return CAUGHT;
      end
      return THROW;
    endfunction
  endclass
  function automatic void show(string what, uvm_field_op op);
    string name;
    bit hook;
    name = op.get_op_name();
    hook = op.user_hook_enabled();
    $display("UT: %s name '%s' hook %0d", what, name, hook);
  endfunction
  initial begin
    automatic op_catcher catcher = new();
    automatic uvm_field_op op = new("op");
    uvm_report_cb::add(null, catcher);
    show("before_set", op);
    op.set(UVM_PRINT);
    show("set_print", op);
    op.disable_user_hook();
    show("disabled", op);
    op.flush();
    show("flushed", op);
    op.set(UVM_COPY);
    show("set_copy", op);
  end
endmodule
