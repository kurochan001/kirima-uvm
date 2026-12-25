// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for SEQ-LIB-STATIC, SEQ-LIB-INDEX and SEQ-LIB-NO-SEQUENCER. See
// seq-lib.md. kirimasim does not support uvm_sequence_library; use Verilator.
module automatic seq_lib_controls;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  class item extends uvm_sequence_item;
    `uvm_object_utils(item)
    function new(string name = "item"); super.new(name); endfunction
  endclass

  // Each sequence logs one letter when it runs.
  string log;
  `define SEQ(NAME, LETTER) \
    class NAME extends uvm_sequence #(item); \
      `uvm_object_utils(NAME) \
      function new(string name = `"NAME`"); super.new(name); endfunction \
      task body(); log = {log, LETTER}; #1; endtask \
    endclass
  `SEQ(sa, "a")
  `SEQ(sb, "b")
  `SEQ(sc, "c")
  `SEQ(sd, "d")

  typedef uvm_sequence_library #(item) base_lib;
  class mid_lib extends base_lib;
    `uvm_object_utils(mid_lib)
    `uvm_sequence_library_utils(mid_lib)
    function new(string name = "mid_lib"); super.new(name); endfunction
  endclass
  class leaf_lib extends mid_lib;
    `uvm_object_utils(leaf_lib)
    `uvm_sequence_library_utils(leaf_lib)
    int user_calls;
    function new(string name = "leaf_lib"); super.new(name); endfunction
    function int unsigned select_sequence(int unsigned max);
      return max - (user_calls++ % (max + 1));
    endfunction
    function bit draw(output int unsigned r, output int unsigned c);
      draw = randomize(select_rand);
      r = select_rand;
      draw &= randomize(select_randc);
      c = select_randc;
    endfunction
  endclass
  // This constructor calls the method of the official release.
  class calling_lib extends mid_lib;
    `uvm_object_utils(calling_lib)
    `uvm_sequence_library_utils(calling_lib)
    function new(string name = "calling_lib"); super.new(name); init_sequence_library(); endfunction
  endclass
  // No library macro: the class shares the list of its base class.
  class plain_lib extends mid_lib;
    `uvm_object_utils(plain_lib)
    function new(string name = "plain_lib"); super.new(name); endfunction
  endclass

  function string names(base_lib lib);
    uvm_object_wrapper q[$];
    lib.get_sequences(q);
    names = "";
    foreach (q[i]) names = {names, " ", q[i].get_type_name()};
  endfunction
  function int warnings();
    return uvm_report_server::get_server().get_severity_count(UVM_WARNING);
  endfunction

  task static_lists();
    base_lib b; mid_lib m, m2; leaf_lib l, l2, l3; calling_lib c; plain_lib p;
    int w;
    base_lib::add_typewide_sequence(sa::get_type());
    mid_lib::add_typewide_sequence(sb::get_type());
    leaf_lib::add_typewide_sequence(sc::get_type());
    leaf_lib::add_typewide_sequence(sc::get_type());
    calling_lib::add_typewide_sequence(sd::get_type());
    b = new("b"); m = new("m"); m2 = new("m2"); l = new("l"); l2 = new("l2"); c = new("c"); p = new("p");
    $display("UT: lists base%s | mid%s | leaf%s | calling%s | plain%s", names(b), names(m), names(l), names(c), names(p));
    leaf_lib::add_typewide_sequence(sd::get_type());
    l3 = new("l3");
    $display("UT: added later: existing%s | new%s", names(l), names(l3));

    // A static type of the leaf library.
    w = warnings(); l.remove_sequence(sc::get_type());
    $display("UT: static removal warnings %0d: own%s | other%s | newer%s", warnings() - w, names(l), names(l2), names(l3));
    l3 = new("l3");
    $display("UT: after removal new%s", names(l3));
    w = warnings(); l.remove_sequence(sc::get_type());
    $display("UT: second removal warnings %0d", warnings() - w);
    // Adding it to one instance, or statically again.
    l2.add_sequence(sc::get_type());
    leaf_lib::add_typewide_sequence(sc::get_type());
    l3 = new("l3");
    $display("UT: added again: own%s | other%s | new%s", names(l), names(l2), names(l3));

    // A type that only one instance holds.
    m.add_sequence(sd::get_type());
    m2.add_sequence(sd::get_type());
    w = warnings(); m.remove_sequence(sd::get_type());
    $display("UT: local removal warnings %0d: own%s | other%s", warnings() - w, names(m), names(m2));
    // A static type of a base class, removed through a leaf instance.
    w = warnings(); l.remove_sequence(sb::get_type());
    l3 = new("l3");
    $display("UT: base type warnings %0d: own%s | other%s | mid%s | new%s", warnings() - w, names(l), names(l2), names(m2), names(l3));
    // A static type of the middle library, removed through a middle instance.
    w = warnings(); m.remove_sequence(sb::get_type());
    $display("UT: mid type warnings %0d: own%s | plain%s | leaf%s | base%s", warnings() - w, names(m), names(p), names(l3), names(b));
    w = warnings(); m.remove_sequence(null);
    $display("UT: null warnings %0d", warnings() - w);
  endtask

  task run_all();
    leaf_lib l = new("run"), other = new("other"), empty;
    uvm_sequencer #(item) none = null;
    uvm_sequence_lib_mode modes[3] = '{UVM_SEQ_LIB_RAND, UVM_SEQ_LIB_RANDC, UVM_SEQ_LIB_USER};
    int unsigned r, c, bad; bit ok; int count[string]; int n;
    $display("UT: members%s", names(l));
    n = names(l).len() / 3;
    ok = 1; bad = 0;
    repeat (60) begin ok &= l.draw(r, c); bad += (r >= n) + (c >= n); end
    $display("UT: draws succeeded %0d, outside the list %0d", ok, bad);
    // Another instance removes a member; the last indices drawn may be too high.
    other.remove_sequence(sd::get_type());
    n = names(l).len() / 3;
    foreach (modes[i]) begin
      l.selection_mode = modes[i];
      l.min_random_count = 6; l.max_random_count = 6; l.sequence_count = 6;
      l.set_randomize_enabled(0);
      log = "";
      l.start(none);
      count.delete();
      for (int k = 0; k < log.len(); k++) count[log.substr(k, k)]++;
      $display("UT: mode %s ran %0d members, %0d different of %0d, removed %0d", modes[i].name(), log.len(),
               count.num(), n, count.exists("d"));
      if (modes[i] == UVM_SEQ_LIB_RANDC)
        foreach (count[k]) if (count[k] != 6 / n) $display("UT: %s ran %0d times", k, count[k]);
    end
    n = names(l).len() / 3; ok = 1; bad = 0;
    repeat (60) begin ok &= l.draw(r, c); bad += (r >= n) + (c >= n); end
    $display("UT: draws after running succeeded %0d, outside the list %0d", ok, bad);
    ok = l.randomize();
    $display("UT: whole library randomized %0d, count %0d", ok, l.sequence_count);
    empty = new("empty");
    empty.remove_sequence(sa::get_type()); empty.remove_sequence(sc::get_type());
    ok = empty.randomize();
    $display("UT: empty library%s randomized %0d", names(empty), ok);
  endtask

  initial begin
    uvm_root::get().set_report_severity_action(UVM_WARNING, UVM_COUNT);
    uvm_default_report_server::get_server();
    static_lists();
    run_all();
    $finish;
  end
endmodule
