// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
// Patch 0126: which override the factory finds for types, names, aliases and
// names that are registered later, and how often it asks a type for its name.
// The output must be the same with the library before and after the patch.
module override_scan_controls;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  class base extends uvm_object;
    `uvm_object_utils(base)
    function new(string name = "");
      super.new(name);
    endfunction
  endclass

  `define ITEM(NAME) \
    class NAME extends base; \
      `uvm_object_utils(NAME) \
      function new(string name = ""); \
        super.new(name); \
      endfunction \
    endclass
  `ITEM(first)
  `ITEM(second)
  `ITEM(third)

  // These two types have the same type name "<unknown>".
  class sized #(int SIZE = 1) extends base;
    `uvm_object_param_utils(sized #(SIZE))
    function new(string name = "");
      super.new(name);
    endfunction
    virtual function string get_type_name();
      return $sformatf("sized %0d", SIZE);
    endfunction
  endclass

  // A type that counts the questions for its name and can be registered late.
  class counting extends uvm_object_wrapper;
    string type_name;
    int asked;
    function new(string type_name);
      this.type_name = type_name;
    endfunction
    virtual function uvm_object create_object(string name = "");
      third made = new(name);
      return made;
    endfunction
    virtual function string get_type_name();
      asked++;
      return type_name;
    endfunction
  endclass

  uvm_default_factory factory;
  counting late, early;

  function automatic string name_of(uvm_object_wrapper found);
    if (found == null) return "null";
    if (found == sized #(1)::get_type()) return "sized 1";
    if (found == sized #(2)::get_type()) return "sized 2";
    return found.get_type_name();
  endfunction

  function automatic void show(string title);
    uvm_object_wrapper types[$] = '{base::get_type(), first::get_type(), second::get_type(), third::get_type(),
                                    sized #(1)::get_type(), sized #(2)::get_type(), early, late};
    string names[$] = '{"base", "first", "second", "third", "<unknown>", "", "early", "late", "nobody", "alias", "alias_in_b", "alias_of_third"};
    string paths[$] = '{"", "top.a", "top.b", "top.b.c", "other"};
    $display("UT: == %s", title);
    foreach (paths[p]) begin
      foreach (types[t]) begin
        automatic int before_early = early.asked, before_late = late.asked;
        automatic uvm_object_wrapper found = factory.find_override_by_type(types[t], paths[p]);
        automatic int asked_early = early.asked - before_early, asked_late = late.asked - before_late;
        $display("UT: type %s at '%s': %s, asked %0d and %0d", name_of(types[t]), paths[p], name_of(found), asked_early, asked_late);
      end
      foreach (names[n]) begin
        automatic int before_early = early.asked, before_late = late.asked;
        automatic uvm_object_wrapper found = factory.find_override_by_name(names[n], paths[p]);
        automatic int asked_early = early.asked - before_early, asked_late = late.asked - before_late;
        $display("UT: name %s at '%s': %s, asked %0d and %0d", names[n], paths[p], name_of(found), asked_early, asked_late);
      end
    end
  endfunction

  function automatic void create(string type_name, string path);
    uvm_object made = factory.create_object_by_name(type_name, path, "made");
    $display("UT: created %s at '%s': %s", type_name, path, made == null ? "null" : made.get_type_name());
  endfunction

  initial begin
    void'(uvm_root::get());
    factory = new();
    uvm_factory::set(factory);
    early = new("early");
    late = new("late");
    factory.register(base::get_type());
    factory.register(first::get_type());
    factory.register(second::get_type());
    factory.register(third::get_type());
    factory.register(sized #(1)::get_type());
    factory.register(early);
    show("no overrides");
    factory.set_type_override_by_type(first::get_type(), second::get_type());
    factory.set_type_override_by_name("nobody", "third");
    factory.set_type_override_by_name("late", "first");
    show("types and names that nobody registered");
    factory.set_inst_override_by_type(second::get_type(), third::get_type(), "top.b*");
    factory.set_inst_override_by_name("late", "base", "top.a");
    factory.set_inst_override_by_name("first", "base", "top.b.?");
    show("instances");
    factory.register(late);
    show("the late type is registered");
    // The first override of base stays, because the second does not replace it.
    factory.set_type_override_by_type(base::get_type(), sized #(1)::get_type(), 0);
    factory.set_type_override_by_type(base::get_type(), sized #(2)::get_type(), 0);
    factory.set_type_override_by_type(sized #(2)::get_type(), early);
    show("overrides that do not replace, and types without a name");
    factory.set_type_alias("alias", first::get_type());
    factory.set_inst_alias("alias_in_b", second::get_type(), "top.b*");
    factory.set_type_override_by_name("alias_in_b", "early");
    factory.set_type_override_by_name("alias", "early");
    factory.set_inst_override_by_name("alias_in_b", "first", "top.b.c");
    show("aliases");
    // Only the alias leads from the type third to these overrides.
    factory.set_inst_alias("alias_of_third", third::get_type(), "top.b*");
    factory.set_type_override_by_name("alias_of_third", "first");
    factory.set_inst_alias("alias_of_third", third::get_type(), "other");
    factory.set_inst_override_by_name("alias_of_third", "base", "other");
    show("overrides that only an alias leads to");
    factory.set_type_override_by_name("early", "missing");
    show("an override by a type that nobody registered");
    create("first", "top.b");
    create("alias_in_b", "top.b");
    create("late", "top.a");
    create("nobody", "other");
    create("missing", "other");
    factory.debug_create_by_name("first", "top.b", "made");
    factory.debug_create_by_type(second::get_type(), "top.b", "made");
    factory.debug_create_by_type(base::get_type(), "other", "made");
    factory.print(1);
    $finish;
  end
endmodule
