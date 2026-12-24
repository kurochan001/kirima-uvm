// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for NONE-VERBOSITY, ROOT-SEQUENCE and PACKER-CAPACITY.
// Each line starting with "UT:" is one observation.

`include "uvm_macros.svh"

module base_limit_controls;
  import uvm_pkg::*;

  class counter extends uvm_report_catcher;
    int seen;
    function new(string name = "counter"); super.new(name); endfunction
    virtual function action_e catch();
      if (get_id() != "LIMIT") return THROW;
      seen++;
      return CAUGHT;
    endfunction
    function int taken();
      taken = seen;
      seen = 0;
    endfunction
  endclass

  class reporter extends uvm_report_object;
    function new(string name = "reporter"); super.new(name); endfunction
    function void by_macro();
      `uvm_info("LIMIT", "by the macro", UVM_NONE)
    endfunction
  endclass

  counter c;

  function automatic void verbosities();
    int levels[4] = '{-100, -1, 0, 100};
    int verbosities[4] = '{-1, 0, 1, 200};
    foreach (levels[l]) begin
      reporter r = new("r");
      r.set_report_verbosity_level(levels[l]);
      foreach (verbosities[v]) begin
        $write("UT: level %0d, message %0d: enabled %0d", levels[l], verbosities[v],
               r.uvm_report_enabled(verbosities[v], UVM_INFO, "LIMIT"));
        r.uvm_report_info("LIMIT", "by the method", verbosities[v]);
        $write(", uvm_report_info %0d", c.taken());
        r.uvm_report(UVM_INFO, "LIMIT", "by uvm_report", verbosities[v]);
        $write(", uvm_report %0d", c.taken());
        r.uvm_report(UVM_INFO, "LIMIT", "already checked", verbosities[v], "", 0, "", 1);
        $write(", checked before %0d", c.taken());
        r.uvm_report_warning("LIMIT", "a warning", verbosities[v]);
        $display(", warning %0d", c.taken());
      end
      r.by_macro();
      $display("UT: level %0d, uvm_info with UVM_NONE: %0d", levels[l], c.taken());
    end
  endfunction

  class sequence_type extends uvm_sequence#(uvm_sequence_item);
    function new(string name = "sequence_type"); super.new(name); endfunction
  endclass

  function automatic void show(string label, uvm_sequence_item item);
    uvm_sequence_base root = item.get_root_sequence();
    $display("UT: root of %s: %s, name '%s', path '%s'", label,
             root == null ? "null" : root.get_name(), item.get_root_sequence_name(),
             item.get_sequence_path());
  endfunction

  function automatic void roots();
    sequence_type top = new("top"), child = new("child"), leaf = new("leaf");
    uvm_sequence_item item = new("item");
    show("a sequence", top);
    show("an item", item);
    child.set_item_context(top);
    leaf.set_item_context(child);
    item.set_item_context(leaf);
    show("the child", child);
    show("the leaf", leaf);
    show("the item of the leaf", item);
    top.set_name("renamed");
    show("the leaf after a new name", leaf);
    child.set_parent_sequence(null);
    show("the child without parent", child);
    show("the leaf of that child", leaf);
  endfunction

  function automatic bit [7:0] pattern(int index);
    return 8'(index * 37 + 11);
  endfunction

  function automatic void capacity();
    int sizes[6] = '{8, 32696, 32704, 32712, 32760, 32768};
    foreach (sizes[s]) begin
      uvm_packer packer = new("packer"), other = new("other"), third = new("third");
      byte unsigned bytes[];
      int unsigned ints[];
      int bad = 0, bad_bytes = 0, bad_ints = 0, size;
      packer.flush();
      for (int i = 0; i < sizes[s] / 8; i++) packer.pack_field_int(pattern(i), 8);
      size = packer.get_packed_size();
      packer.get_packed_bytes(bytes);
      other.flush();
      other.set_packed_bytes(bytes);
      packer.get_packed_ints(ints);
      third.flush();
      third.set_packed_ints(ints);
      for (int i = 0; i < sizes[s] / 8; i++) begin
        if (packer.unpack_field_int(8) !== pattern(i)) bad++;
        if (other.unpack_field_int(8) !== pattern(i)) bad_bytes++;
        if (third.unpack_field_int(8) !== pattern(i)) bad_ints++;
      end
      $write("UT: packed %0d bits: size %0d, %0d bytes, %0d ints", sizes[s], size, bytes.size(),
             ints.size());
      $display(", wrong bytes %0d, through bytes %0d, through ints %0d, left %0d", bad, bad_bytes,
               bad_ints, packer.get_packed_size());
    end
  endfunction

  initial begin
    c = new("c");
    uvm_report_cb::add(null, c);
    verbosities();
    roots();
    capacity();
    $finish;
  end
endmodule
