// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0045 (DOMAINS-LIST). The controls list the domains
// before anything requests the common domain, after a new domain, and after
// get_common_domain, and print the entries and whether the common and uvm
// domains are the ones that get_common_domain and get_uvm_domain return.
`include "uvm_macros.svh"
module domains_list_controls;
  import uvm_pkg::*;
  function automatic void show(string when);
    uvm_domain domains[string];
    string names = "";
    uvm_domain::get_domains(domains);
    foreach (domains[name]) names = {names, " ", name};
    $display("UT: %s entries%s", when, names == "" ? " none" : names);
  endfunction
  initial begin
    uvm_domain custom, common;
    uvm_domain domains[string];
    show("first");
    custom = new("custom_domain");
    show("after_new");
    common = uvm_domain::get_common_domain();
    show("after_common");
    uvm_domain::get_domains(domains);
    $display("UT: same common %0d uvm %0d custom %0d run_phase %0d", domains["common"] == common,
             domains["uvm"] == uvm_domain::get_uvm_domain(), domains["custom_domain"] == custom,
             common.find(uvm_run_phase::get()) != null);
  end
endmodule
