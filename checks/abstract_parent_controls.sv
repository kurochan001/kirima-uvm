// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0047 (ABSTRACT-PARENT). The controls ask a factory to
// create an abstract component through its registry, first with a parent and
// then without one, with no override. For each request they print the number
// of errors, whether the result is null, how many constructors ran, and the
// error message. The official release stops on a null handle in the second
// request, so it prints only the first line.

`include "uvm_macros.svh"

module abstract_parent_controls;
  import uvm_pkg::*;

  virtual class subject extends uvm_component;
    static int made = 0;
    function new(string name, uvm_component parent);
      super.new(name, parent);
      made++;
    endfunction
    pure virtual function int marker();
  endclass

  typedef uvm_abstract_component_registry #(subject, "subject_proxy") registry;

  class holder extends uvm_component;
    function new(string name);
      super.new(name, null);
    endfunction
  endclass

  class catcher extends uvm_report_catcher;
    int errors;
    string text;
    function new(string name = "catcher");
      super.new(name);
    endfunction
    virtual function action_e catch();
      if (get_severity() == UVM_ERROR) begin
        errors++;
        text = {get_id(), ": ", get_message()};
        return CAUGHT;
      end
      return THROW;
    endfunction
  endclass

  function automatic void request(string label, uvm_default_factory f, uvm_component parent,
                                  catcher c);
    uvm_component made;
    c.errors = 0;
    c.text = "";
    made = f.create_component_by_type(registry::get(), "", "unimplemented", parent);
    $display("UT: %s errors %0d null %0d constructors %0d message %s", label, c.errors,
             made == null, subject::made, c.text);
  endfunction

  initial begin
    automatic uvm_default_factory f = new();
    automatic holder h = new("holder");
    automatic catcher c = new();
    f.register(registry::get());
    uvm_report_cb::add(null, c);
    request("parent", f, h, c);
    request("no_parent", f, null, c);
  end
endmodule
