// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0009 (SEQ-API). Built without a define, the controls call
// the accessors of IEEE 1800.2-2020 14.4.4.1 to 14.4.4.4, which only the
// fix-mode build has. Built with -DSEQ_API_VARIABLES, they read and write the
// public variables and the protected counter instead, which every build has.
// The fix mode should print the same lines through the accessors as the
// official release prints through the variables.
//
// kirimasim does not elaborate uvm_sequence_library, because the class
// declares a 16-bit randc variable; run the controls with Verilator.

`include "uvm_macros.svh"

`ifdef SEQ_API_VARIABLES
`define SEQ_API_GET_MODE(l) l.selection_mode
`define SEQ_API_SET_MODE(l, v) l.selection_mode = v
`define SEQ_API_GET_MIN(l) l.min_random_count
`define SEQ_API_SET_MIN(l, v) l.min_random_count = v
`define SEQ_API_GET_MAX(l) l.max_random_count
`define SEQ_API_SET_MAX(l, v) l.max_random_count = v
`define SEQ_API_EXECUTED(l) l.counter()
`else
`define SEQ_API_GET_MODE(l) l.get_selection_mode()
`define SEQ_API_SET_MODE(l, v) l.set_selection_mode(v)
`define SEQ_API_GET_MIN(l) l.get_min_random_count()
`define SEQ_API_SET_MIN(l, v) l.set_min_random_count(v)
`define SEQ_API_GET_MAX(l) l.get_max_random_count()
`define SEQ_API_SET_MAX(l, v) l.set_max_random_count(v)
`define SEQ_API_EXECUTED(l) l.get_num_sequences_executed()
`endif

package seq_api_controls_pkg;
  import uvm_pkg::*;

  class item extends uvm_sequence_item;
    `uvm_object_utils(item)
    function new(string name = "item");
      super.new(name);
    endfunction
  endclass

  typedef class seq_lib;

  // A member that records the library's count while it runs and sends no
  // item, so the sequencer needs no driver.
  class member extends uvm_sequence #(item);
    `uvm_object_utils(member)
    static int unsigned seen[$];
    function new(string name = "member");
      super.new(name);
    endfunction
    virtual task body();
      seq_lib parent;
      if ($cast(parent, get_parent_sequence())) seen.push_back(`SEQ_API_EXECUTED(parent));
      #1;
    endtask
  endclass

  class seq_lib extends uvm_sequence_library #(item);
    `uvm_object_utils(seq_lib)
    function new(string name = "seq_lib");
      super.new(name);
    endfunction
    function int unsigned counter();
      return sequences_executed;
    endfunction
    virtual function int unsigned select_sequence(int unsigned max);
      return 0;
    endfunction
  endclass

  class controls extends uvm_test;
    `uvm_component_utils(controls)
    uvm_sequencer #(item) sequencer;
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
    virtual function void build_phase(uvm_phase phase);
      sequencer = uvm_sequencer #(item)::type_id::create("sequencer", this);
    endfunction

    function string state(seq_lib l);
      return $sformatf("mode %s min %0d max %0d", `SEQ_API_GET_MODE(l).name(),
                       `SEQ_API_GET_MIN(l), `SEQ_API_GET_MAX(l));
    endfunction

    virtual task run_phase(uvm_phase phase);
      seq_lib a = new("a"), b = new("b"), c = new("c");
      string during;
      phase.raise_objection(this);

      $display("UT: defaults %s executed %0d", state(a), `SEQ_API_EXECUTED(a));

      `SEQ_API_SET_MODE(a, UVM_SEQ_LIB_USER);
      `SEQ_API_SET_MIN(a, 2);
      `SEQ_API_SET_MAX(a, 3);
      $display("UT: set %s variables %s %0d %0d peer %s", state(a), a.selection_mode.name(),
               a.min_random_count, a.max_random_count, state(b));

      a.selection_mode = UVM_SEQ_LIB_RANDC;
      a.min_random_count = 4;
      a.max_random_count = 5;
      $display("UT: variables written %s", state(a));

      c.add_sequence(member::get_type());
      `SEQ_API_SET_MODE(c, UVM_SEQ_LIB_USER);
      `SEQ_API_SET_MIN(c, 3);
      `SEQ_API_SET_MAX(c, 3);
      if (c.randomize(sequence_count) == 0) $display("UT: randomize failed");
      c.start(sequencer);
      foreach (member::seen[i]) during = $sformatf("%s %0d", during, member::seen[i]);
      $display("UT: run count %0d during%s after %0d", c.sequence_count, during,
               `SEQ_API_EXECUTED(c));

      phase.drop_objection(this);
    endtask
  endclass
endpackage

module seq_api_controls;
  import uvm_pkg::*;
  import seq_api_controls_pkg::*;
  initial run_test("controls");
endmodule
