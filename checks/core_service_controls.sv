// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for CORE-SERVICE-BASE. The core service extends uvm_coreservice_t
// and implements only the methods of IEEE 1800.2-2020 F.4.1.4, with a default
// service that does the work. Each line starting with "UT:" is one
// observation. The official release rejects this file.

`include "uvm_macros.svh"

// Declares one method that passes the call on to the default service.
`define PASS_GET(TYPE, NAME) \
  virtual function TYPE NAME(); return work.NAME(); endfunction
`define PASS_SET(TYPE, NAME, ARG) \
  virtual function void NAME(TYPE ARG); work.NAME(ARG); endfunction

module core_service_controls;
  import uvm_pkg::*;

  class standard_service extends uvm_coreservice_t;
    uvm_default_coreservice_t work = new;
    `PASS_GET(uvm_root, get_root)
    `PASS_GET(uvm_factory, get_factory)
    `PASS_SET(uvm_factory, set_factory, f)
    `PASS_GET(uvm_report_server, get_report_server)
    `PASS_SET(uvm_report_server, set_report_server, server)
    `PASS_GET(uvm_tr_database, get_default_tr_database)
    `PASS_SET(uvm_tr_database, set_default_tr_database, db)
    `PASS_GET(uvm_visitor#(uvm_component), get_component_visitor)
    `PASS_SET(uvm_visitor#(uvm_component), set_component_visitor, v)
    `PASS_GET(int, get_phase_max_ready_to_end)
    `PASS_SET(int, set_phase_max_ready_to_end, max)
    `PASS_GET(uvm_printer, get_default_printer)
    `PASS_SET(uvm_printer, set_default_printer, printer)
    `PASS_GET(uvm_packer, get_default_packer)
    `PASS_SET(uvm_packer, set_default_packer, packer)
    `PASS_GET(uvm_comparer, get_default_comparer)
    `PASS_SET(uvm_comparer, set_default_comparer, comparer)
    `PASS_GET(uvm_copier, get_default_copier)
    `PASS_SET(uvm_copier, set_default_copier, copier)
    `PASS_GET(int unsigned, get_global_seed)
    `PASS_GET(bit, get_uvm_seeding)
    `PASS_SET(bit, set_uvm_seeding, enable)
    `PASS_GET(uvm_resource_pool, get_resource_pool)
    `PASS_SET(uvm_resource_pool, set_resource_pool, pool)
    `PASS_GET(int unsigned, get_resource_pool_default_precedence)
    `PASS_SET(int unsigned, set_resource_pool_default_precedence, precedence)
  endclass

  standard_service service;

  class test extends uvm_test;
    `uvm_component_utils(test)
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
    virtual function void build_phase(uvm_phase phase);
      uvm_coreservice_t cs = uvm_coreservice_t::get();
      $display("UT: build: service used %0d, state %s", cs == service,
               get_core_state().name());
      $display("UT: build: hopper kept %0d, runner kept %0d",
               cs.get_phase_hopper() != null && cs.get_phase_hopper() == cs.get_phase_hopper(),
               cs.get_test_runner() != null && cs.get_test_runner() == cs.get_test_runner());
    endfunction
    virtual task run_phase(uvm_phase phase);
      phase.raise_objection(this);
      #5;
      $display("UT: run: time %0t, state %s", $time, get_core_state().name());
      phase.drop_objection(this);
    endtask
    virtual function void final_phase(uvm_phase phase);
      uvm_report_server server = uvm_report_server::get_server();
      $display("UT: final: errors %0d", server.get_severity_count(UVM_ERROR));
    endfunction
  endclass

  initial begin
    service = new;
    uvm_init(service);
    $display("UT: init: state %s, default printer set %0d", get_core_state().name(),
             uvm_default_printer != null);
    run_test("test");
  end
endmodule
