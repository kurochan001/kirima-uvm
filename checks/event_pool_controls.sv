// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// The content of event pools and of pools of other types.

module event_pool_controls;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  class beat extends uvm_sequence_item;
    `uvm_object_utils(beat)
    function new(string name = "beat");
      super.new(name);
    endfunction
  endclass

  function automatic string keys(uvm_event_pool pool);
    string key;
    keys = "";
    if (pool.first(key)) do keys = {keys, " ", key}; while (pool.next(key));
    if (keys == "") keys = " none";
  endfunction

  function automatic string backward(uvm_event_pool pool);
    string key;
    backward = "";
    if (pool.last(key)) do backward = {backward, " ", key}; while (pool.prev(key));
    if (backward == "") backward = " none";
  endfunction

  initial begin
    automatic uvm_event_pool a = new("a"), b = new("b"), c = new("c"), d = new("d");
    automatic uvm_event_pool e = new("e"), f = new("f"), g = new("g");
    automatic uvm_barrier_pool barriers = new("barriers");
    automatic uvm_object_string_pool #(uvm_barrier) others = new("others");
    automatic uvm_pool #(string, int) numbers = new("numbers");
    automatic beat item = new("item");
    uvm_event #(uvm_object) own, first_begin;
    string key;

    $display("UT: exists: %0d %0d %0d, other name %0d", a.exists("begin"), a.exists("accept"),
             a.exists("end"), a.exists("other"));
    $display("UT: num: %0d", b.num());
    $display("UT: forward:%s", keys(c));
    $display("UT: backward:%s", backward(d));

    // An event that the user adds or gets first stays.
    own = new("own");
    e.add("accept", own);
    first_begin = e.get("begin");
    $display("UT: added first: num %0d, own accept %0d, same begin %0d", e.num(),
             e.get("accept") == own, e.get("begin") == first_begin);
    e.delete("accept");
    $display("UT: deleted: accept %0d, keys%s", e.exists("accept"), keys(e));

    // Copies share the events.
    f.copy(b);
    $display("UT: copy: num %0d, same end %0d", f.num(), f.get("end") == b.get("end"));
    f.delete("end");
    $display("UT: copy after delete:%s, original:%s", keys(f), keys(b));

    a = new("a");
    c = new("c");
    c.copy(a);
    $display("UT: copy of an unused pool:%s, same begin %0d", keys(c), c.get("begin") == a.get("begin"));

    void'(g.get("mine"));
    key = g.sprint();
    $display("UT: printed: begin %0d, accept %0d, end %0d, mine %0d", uvm_is_match("*[begin]*", key),
             uvm_is_match("*[accept]*", key), uvm_is_match("*[end]*", key),
             uvm_is_match("*[mine]*", key));

    $display("UT: transaction:%s", keys(item.get_event_pool()));
    $display("UT: global:%s", keys(uvm_event_pool::get_global_pool()));
    void'(barriers.get("mine"));
    void'(numbers.get("mine"));
    $display("UT: other pools: barriers %0d, empty %0d, numbers %0d", barriers.num(),
             others.num(), numbers.num());
    // The number of objects shows whether get creates more than it returns.
    a = new("a");
    void'(a.get("mine"));
    $display("UT: objects made by new and get: %0d", uvm_object::get_inst_count() - a.get_inst_id());
    $finish;
  end
endmodule
