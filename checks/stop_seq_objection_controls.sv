// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0062 (STOP-SEQ-OBJECTION). In the run phase, sequences
// with the run phase as their starting phase wait in their bodies, and the
// controls print the objection count of each sequence before and after it is
// stopped: by stop_sequences for one sequence with an automatic objection,
// for a parent and its child that both have one, and for one sequence
// without one, and by kill for comparison. A report catcher counts the error
// messages. After each case the test drops what is left, so the phase can
// end.

`include "uvm_macros.svh"

module stop_seq_objection_controls;
  import uvm_pkg::*;

  int errors;

  class catcher extends uvm_report_catcher;
    function new(string name = "catcher");
      super.new(name);
    endfunction
    virtual function action_e catch();
      if (get_severity() == UVM_ERROR) begin
        errors++;
        return CAUGHT;
      end
      return THROW;
    endfunction
  endclass

  class item extends uvm_sequence_item;
    `uvm_object_utils(item)
    function new(string name = "item");
      super.new(name);
    endfunction
  endclass

  class waiter extends uvm_sequence #(item);
    `uvm_object_utils(waiter)
    waiter child;
    bit in_body, late_write;
    function new(string name = "waiter");
      super.new(name);
    endfunction
    task body();
      if (child != null)
        fork
          child.start(m_sequencer, this);
        join_none
      in_body = 1;
      #10;
      late_write = 1;
    endtask
  endclass

  class t extends uvm_test;
    `uvm_component_utils(t)
    uvm_sequencer #(item) sqr;
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
    function void build_phase(uvm_phase phase);
      catcher c = new();
      uvm_report_cb::add(null, c);
      sqr = new("sqr", this);
    endfunction

    function waiter make(string name, uvm_phase phase, bit automatic_objection);
      waiter w = new(name);
      w.set_starting_phase(phase);
      w.set_automatic_phase_objection(automatic_objection);
      return w;
    endfunction

    task run_case(string name, uvm_phase phase, waiter seqs[$], bit use_kill);
      uvm_objection o = phase.get_objection();
      string counts0, counts1;
      fork
        seqs[0].start(sqr);
      join_none
      wait (seqs[seqs.size() - 1].in_body);
      #1;
      foreach (seqs[i]) counts0 = {counts0, $sformatf(" %0d", o.get_objection_count(seqs[i]))};
      if (use_kill) seqs[0].kill();
      else sqr.stop_sequences();
      #1;
      foreach (seqs[i]) counts1 = {counts1, $sformatf(" %0d", o.get_objection_count(seqs[i]))};
      $display("UT: %s: counts before%s after%s errors %0d", name, counts0, counts1, errors);
      #10;
      foreach (seqs[i]) begin
        if (seqs[i].late_write) $display("UT: %s: %s wrote after the stop", name, seqs[i].get_name());
        if (o.get_objection_count(seqs[i]) > 0)
          o.drop_objection(seqs[i], "", o.get_objection_count(seqs[i]));
      end
      errors = 0;
    endtask

    task run_phase(uvm_phase phase);
      waiter p, c;
      phase.raise_objection(this);
      run_case("stop_sequences, one sequence", phase, '{make("one", phase, 1)}, 0);
      p = make("parent", phase, 1);
      c = make("child", phase, 1);
      p.child = c;
      run_case("stop_sequences, parent and child", phase, '{p, c}, 0);
      run_case("stop_sequences, no automatic objection", phase, '{make("plain", phase, 0)}, 0);
      run_case("kill, one sequence", phase, '{make("killed", phase, 1)}, 1);
      phase.drop_objection(this);
    endtask
  endclass

  initial run_test("t");
endmodule
