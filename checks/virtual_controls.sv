// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0005 (VIRTUAL). Direct construction of
// uvm_reg_mem_built_in_seq is a compile-time check and is left to the suite's
// test. These controls use only code that compiles in both libraries: the
// factory with and without an override, and a derived class that selects the
// tests. Each line prints what was created and the errors caught.

`include "uvm_macros.svh"

module virtual_controls;
  import uvm_pkg::*;

  class selected extends uvm_reg_mem_built_in_seq;
    `uvm_object_utils(selected)
    function new(string name = "selected");
      super.new(name);
    endfunction
  endclass

  class catcher extends uvm_report_catcher;
    string caught;
    virtual function action_e catch();
      if (get_severity() inside {UVM_WARNING, UVM_ERROR, UVM_FATAL}) begin
        if (caught != "") caught = {caught, ","};
        caught = {caught, get_id()};
        return CAUGHT;
      end
      return THROW;
    endfunction
  endclass

  function automatic string describe(uvm_object created);
    if (created == null) return "null";
    return created.get_type_name();
  endfunction

  initial begin
    catcher reports;
    uvm_reg_mem_built_in_seq made;
    selected derived;
    uvm_factory factory;
    reports = new();
    factory = uvm_factory::get();
    uvm_report_cb::add(null, reports);

    derived = selected::type_id::create("derived");
    $display("UT: derived %s tests %h reports [%s]", describe(derived), derived.tests,
             reports.caught);
    reports.caught = "";

    made = uvm_reg_mem_built_in_seq::type_id::create("plain");
    $display("UT: create without override %s reports [%s]", describe(made), reports.caught);
    reports.caught = "";

    $display("UT: by name without override %s reports [%s]",
             describe(factory.create_object_by_name("uvm_reg_mem_built_in_seq", "", "named")),
             reports.caught);
    reports.caught = "";

    uvm_reg_mem_built_in_seq::type_id::set_type_override(selected::get_type());
    made = uvm_reg_mem_built_in_seq::type_id::create("overridden");
    $display("UT: create with override %s reports [%s]", describe(made), reports.caught);
    reports.caught = "";

    $display("UT: type name %s", uvm_reg_mem_built_in_seq::type_id::type_name());
  end
endmodule
