// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0040 (POOL-LOOKUP). Part one calls the four lookups of a
// derived pool through a uvm_resource_pool handle and prints which ones
// reached the overrides. Part two calls lookup_name on a pool with one
// resource and counts the warnings and the spelling check infos of each call.
`include "uvm_macros.svh"
module pool_lookup_controls;
  import uvm_pkg::*;
  class counting_pool extends uvm_resource_pool;
    int name_calls, type_calls, regex_calls, scope_calls;
    function uvm_resource_types::rsrc_q_t lookup_name(string scope = "", string name,
                                                     uvm_resource_base type_handle = null,
                                                     bit rpterr = 1);
      name_calls++;
      return super.lookup_name(scope, name, type_handle, rpterr);
    endfunction
    function uvm_resource_types::rsrc_q_t lookup_type(string scope = "",
                                                     uvm_resource_base type_handle);
      type_calls++;
      return super.lookup_type(scope, type_handle);
    endfunction
    function uvm_resource_types::rsrc_q_t lookup_regex(string re, scope);
      regex_calls++;
      return super.lookup_regex(re, scope);
    endfunction
    function uvm_resource_types::rsrc_q_t lookup_scope(string scope);
      scope_calls++;
      return super.lookup_scope(scope);
    endfunction
  endclass
  class lookup_catcher extends uvm_report_catcher;
    int warnings, infos;
    function new();
      super.new("lookup_catcher");
    endfunction
    virtual function action_e catch();
      if (get_id() == "UVM/RSRC/NO_MATCH" && get_severity() == UVM_WARNING) warnings++;
      else if (get_id() == "UVM/CONFIGDB/SPELLCHK") infos++;
      else return THROW;
      return CAUGHT;
    endfunction
  endclass
  lookup_catcher c;
  uvm_resource_pool pool;
  function automatic void lookup(string what, string scope, string name, bit rpterr);
    uvm_resource_types::rsrc_q_t q;
    int warnings = c.warnings, infos = c.infos;
    q = pool.lookup_name(scope, name, null, rpterr);
    $display("UT: %s found %0d warnings %0d spelling %0d", what, q.size(), c.warnings - warnings,
             c.infos - infos);
  endfunction
  initial begin
    automatic counting_pool counting = new();
    automatic uvm_resource#(int) slot = new("slot");
    uvm_resource_types::rsrc_q_t q;
    pool = counting;
    q = pool.lookup_name("top", "slot");
    q = pool.lookup_type("top", uvm_resource#(int)::get_type());
    q = pool.lookup_regex("sl.*", "top");
    q = pool.lookup_scope("top");
    $display("UT: overrides name %0d type %0d regex %0d scope %0d", counting.name_calls,
             counting.type_calls, counting.regex_calls, counting.scope_calls);
    c = new();
    uvm_report_cb::add(null, c);
    pool = new();
    pool.set_scope(slot, "top.*");
    lookup("match", "top.leaf", "slot", 1);
    lookup("unknown_name", "top.leaf", "slit", 1);
    lookup("unknown_name_quiet", "top.leaf", "slit", 0);
    lookup("other_scope", "elsewhere", "slot", 1);
    lookup("other_scope_quiet", "elsewhere", "slot", 0);
    lookup("empty_name", "top.leaf", "", 1);
  end
endmodule
