// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Patch 0123: get_all without callbacks, with callbacks for all objects and for
// single objects, and into a list that is not empty. The output must be the
// same with the library before and after the patch.
module callback_list_controls;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  class hook extends uvm_callback;
    function new(string name);
      super.new(name);
    endfunction
  endclass

  class holder extends uvm_component;
    `uvm_register_cb(holder, hook)
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
  endclass

  class event_hook extends uvm_event_callback #(uvm_object);
    function new(string name);
      super.new(name);
    endfunction
    virtual function bit pre_trigger(uvm_event #(uvm_object) e, uvm_object data);
      $display("UT: %s before %s", get_name(), e.get_name());
      return 0;
    endfunction
    virtual function void post_trigger(uvm_event #(uvm_object) e, uvm_object data);
      $display("UT: %s after %s", get_name(), e.get_name());
    endfunction
  endclass

  typedef uvm_callbacks #(holder, hook) hooks;

  function automatic void show(string text, holder of, hook start = null);
    hook list[$];
    string names;
    if (start != null) list.push_back(start);
    hooks::get_all(list, of);
    foreach (list[i]) names = {names, " ", list[i].get_name()};
    $display("UT: %s, %s:%s", text, of == null ? "all objects" : of.get_name(), names);
  endfunction

  function automatic void show_all(string text, holder a, holder b);
    hook extra = new("extra");
    show(text, null);
    show(text, a);
    show(text, b);
    show(text, b, extra);
  endfunction

  initial begin
    automatic holder a = new("a", null);
    automatic holder b = new("b", null);
    automatic hook one = new("one"), two = new("two"), every = new("every");
    automatic uvm_event #(uvm_object) e = new("e"), f = new("f");
    automatic event_hook single = new("single"), general = new("general");
    show_all("no callback", a, b);
    hooks::add(a, one);
    show_all("one for a", a, b);
    hooks::add(null, every);
    show_all("and one for all", a, b);
    hooks::add(b, two, UVM_PREPEND);
    show_all("and one for b in front", a, b);
    hooks::delete(null, every);
    show_all("without the one for all", a, b);
    hooks::delete(a, one);
    hooks::delete(b, two);
    show_all("all deleted", a, b);

    e.trigger();
    uvm_callbacks #(uvm_event #(uvm_object), uvm_event_callback #(uvm_object))::add(e, single);
    e.reset();
    e.trigger();
    f.trigger();
    uvm_callbacks #(uvm_event #(uvm_object), uvm_event_callback #(uvm_object))::add(null, general);
    e.reset();
    f.reset();
    e.trigger();
    f.trigger();
    $finish;
  end
endmodule
