// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0032 (OBJECTORS). Three objects raise an objection, one
// of them twice. The controls drop the objections one by one and print the
// names that get_objectors lists, sorted, with the total count. The controls
// do not call run_test, so the background process that removes the entries
// of objects without objections and propagates the drops does not run.
`include "uvm_macros.svh"
module objectors_controls;
  import uvm_pkg::*;
  class item extends uvm_object;
    function new(string name = "item");
      super.new(name);
    endfunction
  endclass
  uvm_objection objection;
  function automatic void show(string when);
    uvm_object list[$];
    string names[$];
    string text;
    objection.get_objectors(list);
    foreach (list[i]) names.push_back(list[i].get_name());
    names.sort();
    foreach (names[i]) text = {text, " ", names[i]};
    $display("UT: %s total %0d objectors%s", when, objection.get_objection_total(), text);
  endfunction
  initial begin
    automatic item a = new("a");
    automatic item b = new("b");
    automatic item c = new("c");
    objection = new("objection");
    objection.raise_objection(a);
    objection.raise_objection(b, "", 2);
    objection.raise_objection(c);
    show("raised");
    objection.drop_objection(a);
    show("a_dropped");
    objection.drop_objection(b);
    show("b_once");
    objection.drop_objection(b);
    show("b_twice");
    objection.raise_objection(a);
    show("a_again");
  end
endmodule
