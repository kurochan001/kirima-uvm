// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0027 (SHALLOW). Each tree has a root with three object
// fields, each with a child of its own: child with the default flag, deep
// with UVM_DEEP and flat with UVM_SHALLOW. The controls print, compare, copy
// and record a tree with the recursion policies UVM_DEEP, UVM_SHALLOW and
// UVM_DEFAULT_POLICY. For printing, comparing and recording they print which
// of the seven nodes had their user hook called, in the order root, child,
// child.child, deep, deep.child, flat and flat.child. For copying they print
// which of the six nodes below the root the copy shares with the source. They
// also print the depth of active objects after each operation.
`include "uvm_macros.svh"
module shallow_controls;
  import uvm_pkg::*;
  class node extends uvm_object;
    node child, deep, flat;
    int n_print, n_compare, n_record;
    `uvm_object_utils_begin(node)
      `uvm_field_object(child, UVM_DEFAULT)
      `uvm_field_object(deep, UVM_ALL_ON | UVM_DEEP)
      `uvm_field_object(flat, UVM_ALL_ON | UVM_SHALLOW)
    `uvm_object_utils_end
    function new(string name = "node");
      super.new(name);
    endfunction
    virtual function void do_print(uvm_printer printer);
      n_print++;
    endfunction
    virtual function bit do_compare(uvm_object rhs, uvm_comparer comparer);
      n_compare++;
      return 1;
    endfunction
    virtual function void do_record(uvm_recorder recorder);
      n_record++;
    endfunction
  endclass
  class tree;
    node n[7];
    function new();
      foreach (n[i]) n[i] = new($sformatf("n%0d", i));
      n[0].child = n[1];
      n[1].child = n[2];
      n[0].deep = n[3];
      n[3].child = n[4];
      n[0].flat = n[5];
      n[5].child = n[6];
    endfunction
    function string visits(int op);
      string s;
      foreach (n[i]) begin
        case (op)
          0: s = {s, $sformatf("%0d", n[i].n_print)};
          1: s = {s, $sformatf("%0d", n[i].n_compare)};
          default: s = {s, $sformatf("%0d", n[i].n_record)};
        endcase
      end
      return s;
    endfunction
  endclass
  class quiet_printer extends uvm_printer;
    virtual function string emit();
      return "";
    endfunction
  endclass
  initial begin
    automatic uvm_recursion_policy_enum modes[3] = '{UVM_DEEP, UVM_SHALLOW, UVM_DEFAULT_POLICY};
    automatic string file = "shallow_controls.log";
    automatic uvm_text_tr_database db = new("db");
    uvm_tr_stream s;
    uvm_recorder r;
    int fd;
    foreach (modes[i]) begin
      automatic quiet_printer p = new();
      automatic tree t = new();
      p.set_recursion_policy(modes[i]);
      p.print_object("root", t.n[0]);
      $display("UT: print %s visits %s depth %0d", modes[i].name(), t.visits(0),
               p.get_active_object_depth());
    end
    foreach (modes[i]) begin
      automatic uvm_comparer c = new();
      automatic tree lhs = new();
      automatic tree rhs = new();
      bit equal;
      c.set_recursion_policy(modes[i]);
      c.set_threshold(10);
      c.set_verbosity(UVM_DEBUG);
      equal = c.compare_object("root", lhs.n[0], rhs.n[0]);
      $display("UT: compare %s equal %0d result %0d visits %s depth %0d", modes[i].name(), equal,
               c.get_result(), lhs.visits(1), c.get_active_object_depth());
    end
    foreach (modes[i]) begin
      automatic uvm_copier c = new();
      automatic tree src = new();
      automatic node tgt = new("tgt");
      c.set_recursion_policy(modes[i]);
      c.copy_object(tgt, src.n[0]);
      $display("UT: copy %s shared %0d%0d%0d%0d%0d%0d depth %0d", modes[i].name(),
               tgt.child == src.n[1], tgt.child.child == src.n[2], tgt.deep == src.n[3],
               tgt.deep.child == src.n[4], tgt.flat == src.n[5], tgt.flat.child == src.n[6],
               c.get_active_object_depth());
    end
    // The database appends to its file; empty it first.
    fd = $fopen(file, "w");
    $fclose(fd);
    db.set_file_name(file);
    void'(db.open_db());
    s = db.open_stream("s");
    foreach (modes[i]) begin
      automatic tree t = new();
      r = s.open_recorder("r");
      r.set_recursion_policy(modes[i]);
      r.record_object("root", t.n[0]);
      $display("UT: record %s visits %s depth %0d", modes[i].name(), t.visits(2),
               r.get_active_object_depth());
      r.close();
    end
    s.close();
    void'(db.close_db());
  end
endmodule
