// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0059 (KILL-POST-HOOKS). Each case starts a sequence,
// kills it in a different way and prints how many times post_body and
// post_start ran, the state that each hook saw and whether start returned.
// The cases kill the sequence in its body from another process, with and
// without a sequencer; start it with call_pre_post 0; kill it while
// post_body waits; let the body kill its own sequence; stop the sequences
// of the sequencer; kill a parent whose child is in its body; and let such a
// parent kill itself.

`include "uvm_macros.svh"

module kill_post_hooks_controls;
  import uvm_pkg::*;

  class item extends uvm_sequence_item;
    `uvm_object_utils(item)
    function new(string name = "item");
      super.new(name);
    endfunction
  endclass

  class probe extends uvm_sequence #(item);
    `uvm_object_utils(probe)
    int post_body_calls, post_start_calls;
    string seen;
    bit self_kill, slow_post_body, in_body, in_post_body;
    probe child;
    function new(string name = "probe");
      super.new(name);
    endfunction
    function string state_name();
      return get_sequence_state() == UVM_STOPPED ? "stopped" : get_sequence_state().name();
    endfunction
    task body();
      in_body = 1;
      if (child != null)
        fork
          child.start(m_sequencer, this);
        join_none
      #1;
      if (self_kill) kill();
      #20;
    endtask
    task post_body();
      post_body_calls++;
      seen = {seen, " post_body:", state_name()};
      if (slow_post_body) begin
        in_post_body = 1;
        #5;
      end
    endtask
    task post_start();
      post_start_calls++;
      seen = {seen, " post_start:", state_name()};
    endtask
  endclass

  function automatic void show(string name, probe p, bit returned);
    $display("UT: %s: post_body %0d post_start %0d returned %0d state %s,%s",
             name, p.post_body_calls, p.post_start_calls, returned,
             p.get_sequence_state() == UVM_STOPPED ? "stopped" : p.get_sequence_state().name(),
             p.seen == "" ? " none" : p.seen);
  endfunction

  class t extends uvm_test;
    `uvm_component_utils(t)
    uvm_sequencer #(item) sqr;
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
    function void build_phase(uvm_phase phase);
      sqr = new("sqr", this);
    endfunction

    task run_case(string name, probe p, uvm_sequencer_base s, bit call_pre_post, int how);
      bit returned;
      fork
        begin
          p.start(s, null, -1, call_pre_post);
          returned = 1;
        end
        begin
          case (how)
            0: begin wait (p.in_body); #1; p.kill(); end
            1: begin wait (p.in_post_body); #1; p.kill(); end
            2: begin wait (p.in_body); #1; sqr.stop_sequences(); end
            default: ;
          endcase
        end
      join_none
      #30;
      show(name, p, returned);
    endtask

    task run_phase(uvm_phase phase);
      probe p, c;
      phase.raise_objection(this);
      p = new("p");
      run_case("kill in body with a sequencer", p, sqr, 1, 0);
      p = new("p");
      run_case("kill in body without a sequencer", p, null, 1, 0);
      p = new("p");
      run_case("kill in body after call_pre_post 0", p, sqr, 0, 0);
      p = new("p");
      p.slow_post_body = 1;
      run_case("kill in post_body", p, sqr, 1, 1);
      p = new("p");
      p.self_kill = 1;
      run_case("the body kills its own sequence", p, sqr, 1, 3);
      p = new("p");
      run_case("stop_sequences", p, sqr, 1, 2);
      p = new("p");
      c = new("c");
      p.child = c;
      run_case("kill the parent", p, sqr, 1, 0);
      show("its child", c, 0);
      p = new("p");
      c = new("c");
      p.child = c;
      p.self_kill = 1;
      run_case("a parent kills itself", p, sqr, 1, 3);
      show("its child", c, 0);
      phase.drop_objection(this);
    endtask
  endclass

  initial run_test("t");
endmodule
