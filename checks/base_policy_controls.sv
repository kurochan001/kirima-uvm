// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for FLUSH-SETTINGS and PRINTER-COLUMNS. Each line starting with
// "UT:" is one observation. Printed text is shown with its line breaks
// replaced by "|".

`include "uvm_macros.svh"

module base_policy_controls;
  import uvm_pkg::*;

  class leaf extends uvm_object;
    int value;
    `uvm_object_utils_begin(leaf)
      `uvm_field_int(value, UVM_DEFAULT)
    `uvm_object_utils_end
    function new(string name = "leaf"); super.new(name); endfunction
  endclass

  class other_leaf extends leaf;
    `uvm_object_utils(other_leaf)
    function new(string name = "other_leaf"); super.new(name); endfunction
  endclass

  class pair extends uvm_object;
    int first, second;
    leaf child;
    `uvm_object_utils_begin(pair)
      `uvm_field_int(first, UVM_DEFAULT)
      `uvm_field_int(second, UVM_DEFAULT)
      `uvm_field_object(child, UVM_DEFAULT)
    `uvm_object_utils_end
    function new(string name = "pair"); super.new(name); endfunction
  endclass

  // Counts the calls of flush, to see that overrides still run.
  class counting_printer extends uvm_line_printer;
    int flushes;
    function new(string name = ""); super.new(name); endfunction
    virtual function void flush(); super.flush(); flushes++; endfunction
  endclass

  class test_recorder extends uvm_text_recorder;
    `uvm_object_utils(test_recorder)
    function new(string name = "test_recorder"); super.new(name); endfunction
  endclass

  function automatic string flat(string text);
    flat = "";
    foreach (text[i])
      if (text[i] == "\n") flat = {flat, "|"};
      else flat = {flat, text.substr(i, i)};
  endfunction

  function automatic pair make(int first, int second, int value);
    make = new("p");
    make.first = first;
    make.second = second;
    make.child = new("c");
    make.child.value = value;
  endfunction

  function automatic void printers();
    uvm_tree_printer tree = new("tree");
    uvm_table_printer table_p = new("table");
    uvm_line_printer line = new("line");
    counting_printer counted = new("counted");
    pair p = make(1, 2, 3);
    int first_flushes;
    void'(p.get_inst_id());
    $display("UT: columns tree %0d%0d line %0d%0d table %0d%0d",
             tree.get_type_name_enabled(), tree.get_size_enabled(),
             line.get_type_name_enabled(), line.get_size_enabled(),
             table_p.get_type_name_enabled(), table_p.get_size_enabled());
    tree.set_id_enabled(0);
    line.set_id_enabled(0);
    table_p.set_id_enabled(0);
    $display("UT: tree default %s", flat(p.sprint(tree)));
    $display("UT: line default %s", flat(p.sprint(line)));
    tree.set_type_name_enabled(0);
    tree.set_size_enabled(0);
    line.set_type_name_enabled(0);
    line.set_size_enabled(0);
    $display("UT: tree without columns %s", flat(p.sprint(tree)));
    $display("UT: line without columns %s", flat(p.sprint(line)));
    tree.set_indent(4);
    tree.set_separators("[]");
    line.set_separators("<>");
    table_p.set_indent(5);
    $display("UT: tree set %s", flat(p.sprint(tree)));
    $display("UT: tree set again %s", flat(p.sprint(tree)));
    $display("UT: line set %s", flat(p.sprint(line)));
    $display("UT: kept by sprint tree %0d%s line %s table %0d", tree.get_indent(),
             tree.get_separators(), line.get_separators(), table_p.get_indent());
    void'(p.sprint(table_p));
    $display("UT: kept by sprint table %0d", table_p.get_indent());
    tree.flush();
    line.flush();
    table_p.flush();
    $display("UT: after flush tree %0d%s line %0d%s table %0d", tree.get_indent(),
             tree.get_separators(), line.get_indent(), line.get_separators(),
             table_p.get_indent());
    $display("UT: after flush columns tree %0d%0d", tree.get_type_name_enabled(),
             tree.get_size_enabled());
    $display("UT: tree after flush %s", flat(p.sprint(tree)));
    first_flushes = counted.flushes;
    void'(p.sprint(counted));
    $display("UT: flush override runs once per sprint %0d", counted.flushes - first_flushes);
  endfunction

  // Takes the reports of the resource pool out of the log and shows them
  // without instance numbers.
  class pool_reports extends uvm_report_catcher;
    function new(); super.new("pool_reports"); endfunction
    virtual function action_e catch();
      string text = get_message(), shown = "";
      bit number;
      if (!uvm_is_match("UVM/RESOURCE*", get_id())) return THROW;
      foreach (text[i]) begin
        if (text[i] == "@") number = 1;
        else if (!(text[i] inside {["0":"9"]})) number = 0;
        if (!number || text[i] == "@") shown = {shown, text.substr(i, i)};
      end
      $display("UT: %s %s", get_id(), flat(shown));
      return CAUGHT;
    endfunction
  endclass

  function automatic void reports();
    uvm_resource_pool pool = uvm_resource_pool::get();
    uvm_resource#(int) r = new("knob");
    pool_reports catcher = new;
    uvm_resource_types::rsrc_q_t found;
    r.write(7);
    pool.set_scope(r, "top.*");
    found = pool.lookup_name("top.a", "knob", null, 0);
    uvm_report_cb::add(null, catcher);
    pool.print_resources(found);
    pool.dump();
    uvm_report_cb::delete(null, catcher);
  endfunction

  function automatic void comparers();
    uvm_comparer comparer = new("comparer");
    pair a = make(1, 2, 3), b = make(4, 5, 6);
    leaf x = new("x");
    other_leaf y = new("x");
    bit same;
    comparer.set_show_max(0);
    same = a.compare(b, comparer);
    $display("UT: compare threshold 1 same %0d miscompares %0d", same, comparer.get_result());
    comparer.set_threshold(0);
    same = a.compare(b, comparer);
    $display("UT: compare threshold 0 same %0d miscompares %0d kept %0d", same,
             comparer.get_result(), comparer.get_threshold());
    comparer.flush();
    $display("UT: compare after flush threshold %0d miscompares %0d", comparer.get_threshold(),
             comparer.get_result());
    comparer.set_check_type(1);
    $display("UT: compare types checked same %0d", x.compare(y, comparer));
    comparer.set_check_type(0);
    $display("UT: compare types unchecked same %0d kept %0d", x.compare(y, comparer),
             comparer.get_check_type());
    comparer.flush();
    $display("UT: compare after flush check_type %0d", comparer.get_check_type());
  endfunction

  function automatic void copiers();
    uvm_copier copier = new("copier");
    pair a = make(1, 2, 3), b = new("b");
    b.copy(a, copier);
    $display("UT: copy deep shared %0d", b.child == a.child);
    copier.set_recursion_policy(UVM_SHALLOW);
    b.copy(a, copier);
    $display("UT: copy shallow shared %0d kept %0d", b.child == a.child,
             copier.get_recursion_policy() == UVM_SHALLOW);
    copier.flush();
    $display("UT: copy after flush default %0d",
             copier.get_recursion_policy() == UVM_DEFAULT_POLICY);
    b = new("b");
    b.copy(a, copier);
    $display("UT: copy deep after flush shared %0d", b.child == a.child);
  endfunction

  function automatic void recorders();
    test_recorder recorder = new("recorder");
    recorder.set_default_radix(UVM_DEC);
    recorder.set_id_enabled(0);
    recorder.set_recursion_policy(UVM_SHALLOW);
    recorder.flush();
    $display("UT: recorder after flush radix %s id %0d policy %0d",
             recorder.get_default_radix().name(), recorder.get_id_enabled(),
             recorder.get_recursion_policy() == UVM_DEFAULT_POLICY);
  endfunction

  initial begin
    printers();
    reports();
    comparers();
    copiers();
    recorders();
    $finish;
  end
endmodule
