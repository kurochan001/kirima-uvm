// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0013 (ABSTRACT). Built without a define, the controls
// construct uvm_vreg_cbs itself and derive a resource that implements only
// get_type_handle, which needs the fix mode. Built with -DABSTRACT_OFFICIAL,
// they use a derived callback class and a resource that also implements the
// three methods the official release declares pure, with the bodies that the
// fix mode supplies. Both should print the same lines.

`include "uvm_macros.svh"

module abstract_controls;
  import uvm_pkg::*;

`ifdef ABSTRACT_OFFICIAL
  class vreg_cbs extends uvm_vreg_cbs;
    `uvm_object_utils(vreg_cbs)
    function new(string name = "vreg_cbs");
      super.new(name);
    endfunction
  endclass
  typedef vreg_cbs callback_t;
`else
  typedef uvm_vreg_cbs callback_t;
`endif

  class resource extends uvm_resource_base;
    function new(string name = "");
      super.new(name);
    endfunction
    virtual function uvm_resource_base get_type_handle();
      return null;
    endfunction
`ifdef ABSTRACT_OFFICIAL
    virtual function string m_value_type_name();
      return "?";
    endfunction
    virtual function string m_value_as_string();
      return "?";
    endfunction
    virtual function void set_priority(uvm_resource_types::priority_e pri);
      uvm_resource_pool rp = uvm_resource_pool::get();
      rp.set_priority(this, pri);
    endfunction
`endif
  endclass

  initial begin
    automatic callback_t made = new("made");
    automatic uvm_object created = callback_t::type_id::create("created");
    automatic uvm_callback view = made;
    automatic resource first = new("x"), second = new("x");
    automatic uvm_resource_pool rp = uvm_resource_pool::get();
    automatic uvm_resource_types::rsrc_q_t q;

    $display("UT: callback made %0d created %0d view %0d", made != null, created != null,
             view != null);

    rp.set_scope(first, "*");
    rp.set_scope(second, "*");
    q = rp.lookup_name("top", "x", null, 0);
    $display("UT: resource %s, %0d found, first is the first %0d", second.convert2string(),
             q.size(), q.get(0) == first);
    second.set_priority(uvm_resource_types::PRI_HIGH);
    q = rp.lookup_name("top", "x", null, 0);
    $display("UT: after set_priority the first is the second %0d", q.get(0) == second);
  end
endmodule
