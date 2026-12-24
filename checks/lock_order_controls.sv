// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Locks and grabs among item requests. Each line gives the times at which
// sequences got a lock or a grab and the driver received an item.

module lock_order_controls;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  string story;

  function automatic void tell(string what);
    story = $sformatf("%s %0t:%s", story, $time, what);
  endfunction

  class beat extends uvm_sequence_item;
    `uvm_object_utils(beat)
    string tag;
    function new(string name = "beat");
      super.new(name);
    endfunction
  endclass

  // Runs a plan: i item, s start_item, f finish_item, L lock, U unlock,
  // G grab, R ungrab, n item without waiting for its end, c a child with the
  // plan in child_plan, w wait 1.
  class planned extends uvm_sequence #(beat);
    `uvm_object_utils(planned)
    string plan, child_plan;
    bit relevant = 1;
    function new(string name = "planned");
      super.new(name);
    endfunction
    virtual function bit is_relevant();
      return relevant;
    endfunction
    virtual task wait_for_relevant();
      wait (relevant);
    endtask
    virtual task body();
      beat b;
      planned child;
      for (int i = 0; i < plan.len(); i++) begin
        case (plan[i])
          "i", "s": begin
            b = new("b");
            b.tag = get_name();
            start_item(b);
            if (plan[i] == "i") finish_item(b);
          end
          "f": finish_item(b);
          "L": begin lock(); tell({get_name(), "+lock"}); end
          "n": begin
            b = new("b");
            b.tag = get_name();
            b.set_item_context(this, m_sequencer);
            wait_for_grant();
            send_request(b);
          end
          "U": unlock();
          "G": begin grab(); tell({get_name(), "+grab"}); end
          "R": ungrab();
          "c": begin
            child = new({get_name(), "c"});
            child.plan = child_plan;
            child.start(m_sequencer, this);
          end
          default: #1;
        endcase
      end
    endtask
  endclass

  class puller extends uvm_driver #(beat);
    `uvm_component_utils(puller)
    int style;
    int start_at = 2;
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
    virtual task run_phase(uvm_phase phase);
      if (start_at < 0) return;
      #(start_at);
      forever begin
        case (style)
          0: seq_item_port.get_next_item(req);
          1: seq_item_port.get(req);
          default: begin
            seq_item_port.try_next_item(req);
            if (req == null) begin
              #1;
              continue;
            end
          end
        endcase
        tell(req.tag);
        #5;
        if (style != 1) seq_item_port.item_done();
      end
    endtask
  endclass

  class pushed extends uvm_push_driver #(beat);
    `uvm_component_utils(pushed)
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
    virtual task put(beat item);
      tell(item.tag);
      #5;
    endtask
  endclass

  class test extends uvm_test;
    `uvm_component_utils(test)
    uvm_sequencer #(beat) sqr[string];
    puller drv[string];
    uvm_push_sequencer #(beat) push_sqr;
    pushed push_drv;
    string names[$] = '{"fifo", "strict", "get", "try", "idle"};
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
    virtual function void build_phase(uvm_phase phase);
      foreach (names[i]) begin
        sqr[names[i]] = new({"sqr_", names[i]}, this);
        drv[names[i]] = new({"drv_", names[i]}, this);
      end
      sqr["strict"].set_arbitration(UVM_SEQ_ARB_STRICT_FIFO);
      drv["get"].style = 1;
      drv["try"].style = 2;
      drv["idle"].start_at = -1;
      push_sqr = new("push_sqr", this);
      push_drv = new("push_drv", this);
    endfunction
    virtual function void connect_phase(uvm_phase phase);
      foreach (names[i]) drv[names[i]].seq_item_port.connect(sqr[names[i]].seq_item_export);
      push_sqr.req_port.connect(push_drv.req_export);
    endfunction

    // Starts up to four sequences one after another, delay apart.
    task play(string label, uvm_sequencer_base on, string plans[$], int gap = 0,
              string child_plan = "", int quiet = -1, int killed = -1);
      planned s[$];
      time t0 = $time;
      story = "";
      foreach (plans[i]) begin
        planned one = new($sformatf("%c", "A" + i));
        s.push_back(one);
        s[i].plan = plans[i];
        s[i].child_plan = child_plan;
        if (i == quiet) s[i].relevant = 0;
      end
      foreach (plans[i]) begin
        automatic int k = i;
        fork s[k].start(on); join_none
        #0;
        if (gap != 0) #(gap);
      end
      if (killed >= 0) begin
        #1;
        s[killed].kill();
        tell({s[killed].get_name(), "-killed"});
      end
      #60;
      foreach (s[i]) if (!(s[i].get_sequence_state() inside {UVM_FINISHED, UVM_STOPPED})) begin
        tell({s[i].get_name(), " waits"});
        s[i].relevant = 1;
      end
      on.stop_sequences();
      #(100 - ($time - t0));
      $display("UT: %s:%s", label, story);
    endtask

    virtual task run_phase(uvm_phase phase);
      phase.raise_objection(this);
      #10;
      play("lock after an item", sqr["fifo"], '{"i", "LiU"}, 0);
      play("lock between items", sqr["fifo"], '{"i", "i", "LiiU", "i"}, 0);
      play("lock while the driver works", sqr["fifo"], '{"ii", "LiU", "i"}, 1);
      play("two locks", sqr["fifo"], '{"i", "LiU", "LiU", "i"}, 1);
      play("nested lock", sqr["fifo"], '{"i", "LLiUU", "i"}, 1);
      play("grab", sqr["fifo"], '{"i", "i", "GiR"}, 1);
      play("lock and grab", sqr["fifo"], '{"i", "LiU", "GiR"}, 1);
      play("lock inside an own item", sqr["fifo"], '{"sLfU", "i"}, 1);
      play("lock of a child in an item", sqr["fifo"], '{"scf", "i"}, 1, "LU");
      play("child locks alone", sqr["fifo"], '{"i", "ci"}, 1, "LiU");
      play("child locks under a lock", sqr["fifo"], '{"LwwciU", "i"}, 1, "LiU");
      play("sequence ends before its item", sqr["fifo"], '{"n", "LiU"}, 1);
      play("own item sent, then lock", sqr["fifo"], '{"nLiU", "i"}, 1);
      play("killed before sending", sqr["fifo"], '{"swwwwf", "LiU"}, 1, "", -1, 0);
      play("irrelevant request first", sqr["idle"], '{"i", "LU"}, 1, "", 0);
      play("no driver", sqr["idle"], '{"i", "LU"}, 1);
      play("no driver, first killed", sqr["idle"], '{"i", "LU"}, 1, "", -1, 0);
      play("no driver, grab", sqr["idle"], '{"i", "GR"}, 1);
      play("strict order", sqr["strict"], '{"i", "i", "LiU", "i"}, 0);
      play("strict order, driver works", sqr["strict"], '{"i", "LiU", "i"}, 1);
      play("driver with get", sqr["get"], '{"ii", "LiU"}, 1);
      play("driver with try", sqr["try"], '{"ii", "LiU"}, 1);
      play("push sequencer", push_sqr, '{"ii", "LiU", "i"}, 1);
      phase.drop_objection(this);
    endtask
  endclass

  initial begin
    $timeformat(-9, 0, "", 0);
    run_test("test");
  end
endmodule
