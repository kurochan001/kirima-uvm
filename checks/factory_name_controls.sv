// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0037 (FACTORY-NAME). The controls create an object and a
// component by an unregistered name and print the result and the severity of
// BDTYP, which a catcher records. They then look up registered names with
// find_override_by_name and find_override_by_type before and after a type
// override, look up an unregistered name, and create by a registered name.
`include "uvm_macros.svh"
module factory_name_controls;
  import uvm_pkg::*;
  class plain_item extends uvm_object;
    `uvm_object_utils(plain_item)
    function new(string name = "plain_item");
      super.new(name);
    endfunction
  endclass
  class other_item extends plain_item;
    `uvm_object_utils(other_item)
    function new(string name = "other_item");
      super.new(name);
    endfunction
  endclass
  class bdtyp_catcher extends uvm_report_catcher;
    string seen;
    function new();
      super.new("bdtyp_catcher");
    endfunction
    virtual function action_e catch();
      if (get_id() != "BDTYP") return THROW;
      seen = get_severity().name();
      return CAUGHT;
    endfunction
  endclass
  function automatic string type_of(uvm_object_wrapper w);
    return w == null ? "null" : w.get_type_name();
  endfunction
  initial begin
    automatic bdtyp_catcher c = new();
    automatic uvm_factory f = uvm_factory::get();
    uvm_object o;
    uvm_component comp;
    uvm_report_cb::add(null, c);
    o = f.create_object_by_name("missing_item", "env", "o");
    $display("UT: missing object null %0d report %s", o == null, c.seen);
    c.seen = "none";
    comp = f.create_component_by_name("missing_comp", "env", "comp", null);
    $display("UT: missing component null %0d report %s", comp == null, c.seen);
    $display("UT: no_override by_name %s by_type %s", type_of(f.find_override_by_name("plain_item", "env.o")),
             type_of(f.find_override_by_type(plain_item::get_type(), "env.o")));
    $display("UT: unregistered by_name %s", type_of(f.find_override_by_name("missing_item", "env.o")));
    o = f.create_object_by_name("plain_item", "env", "o");
    $display("UT: created %s", o == null ? "null" : o.get_type_name());
    f.set_type_override_by_name("plain_item", "other_item");
    $display("UT: override by_name %s by_type %s", type_of(f.find_override_by_name("plain_item", "env.o")),
             type_of(f.find_override_by_type(plain_item::get_type(), "env.o")));
    $display("UT: override target by_name %s", type_of(f.find_override_by_name("other_item", "env.o")));
    o = f.create_object_by_name("plain_item", "env", "o");
    $display("UT: created_with_override %s", o == null ? "null" : o.get_type_name());
  end
endmodule
