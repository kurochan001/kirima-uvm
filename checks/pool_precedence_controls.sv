// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0043 (POOL-PRECEDENCE). Several resources share a name
// and differ in scope and precedence. The controls print which value
// get_by_name, uvm_resource_db read_by_name and get_by_type select, and the
// order of the queue that sort_by_precedence returns.
`include "uvm_macros.svh"
module pool_precedence_controls;
  import uvm_pkg::*;
  uvm_resource_pool pool;
  function automatic uvm_resource#(int) add(string name, string scope, int value, int unsigned prec);
    uvm_resource#(int) r = new(name);
    r.write(value);
    pool.set_scope(r, scope);
    pool.set_precedence(r, prec);
    return r;
  endfunction
  function automatic int value_of(uvm_resource_base r);
    uvm_resource#(int) ri;
    if (r == null || !$cast(ri, r)) return -1;
    return ri.read();
  endfunction
  initial begin
    uvm_resource_types::rsrc_q_t q;
    string order;
    int value;
    pool = uvm_resource_pool::get();
    void'(add("knob", "top.*", 1, 5));
    void'(add("knob", "top.*", 2, 9));
    void'(add("knob", "top.*", 3, 9));
    void'(add("knob", "other.*", 4, 20));
    void'(add("knob", "top.*", 5, 2));
    $display("UT: get_by_name %0d", value_of(pool.get_by_name("top.leaf", "knob",
                                                               uvm_resource#(int)::get_type(), 0)));
    $display("UT: other_scope %0d", value_of(pool.get_by_name("other.leaf", "knob",
                                                               uvm_resource#(int)::get_type(), 0)));
    void'(uvm_resource_db#(int)::read_by_name("top.leaf", "knob", value));
    $display("UT: read_by_name %0d", value);
    $display("UT: get_by_type %0d", value_of(pool.get_by_type("top.leaf",
                                                               uvm_resource#(int)::get_type())));
    q = pool.lookup_name("top.leaf", "knob", null, 0);
    uvm_resource_pool::sort_by_precedence(q);
    for (int i = 0; i < q.size(); i++) order = {order, $sformatf(" %0d", value_of(q.get(i)))};
    $display("UT: sort_by_precedence%s", order);
  end
endmodule
