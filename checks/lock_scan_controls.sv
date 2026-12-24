// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Patch 0122: items, locks and grabs of six sequences with every arbitration
// mode, and a lock request whose process is killed. The output must be the
// same with the library before and after the patch.
module lock_scan_controls;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  class item extends uvm_sequence_item;
    `uvm_object_utils(item)
    string text;
    function new(string name = "item");
      super.new(name);
    endfunction
  endclass

  class mixed_seq extends uvm_sequence #(item);
    `uvm_object_utils(mixed_seq)
    int kind;
    function new(string name = "mixed_seq");
      super.new(name);
    endfunction
    task send(string text, int priority_);
      item it = item::type_id::create("it");
      it.text = {get_name(), " ", text};
      start_item(it, priority_);
      finish_item(it);
      $display("UT: %0t %s done", $time, it.text);
    endtask
    virtual task body();
      #(kind % 3);
      send("first", 100 + kind * 50);
      case (kind % 3)
        1: begin
          lock();
          $display("UT: %0t %s locks", $time, get_name());
          send("locked", 100);
          unlock();
        end
        2: begin
          grab();
          $display("UT: %0t %s grabs", $time, get_name());
          send("grabbed", 100);
          ungrab();
        end
        default: ;
      endcase
      send("last", 500 - kind * 50);
    endtask
  endclass

  class driver extends uvm_driver #(item);
    `uvm_component_utils(driver)
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
    virtual task run_phase(uvm_phase phase);
      forever begin
        seq_item_port.get_next_item(req);
        $display("UT: %0t drive %s", $time, req.text);
        #4;
        seq_item_port.item_done();
      end
    endtask
  endclass

  class test extends uvm_test;
    `uvm_component_utils(test)
    uvm_sequencer #(item) sequencers[7];
    driver drivers[7];
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
    virtual function void build_phase(uvm_phase phase);
      foreach (sequencers[i]) begin
        sequencers[i] = new($sformatf("sqr%0d", i), this);
        drivers[i] = new($sformatf("drv%0d", i), this);
      end
    endfunction
    virtual function void connect_phase(uvm_phase phase);
      foreach (drivers[i]) drivers[i].seq_item_port.connect(sequencers[i].seq_item_export);
    endfunction
    task run_mode(uvm_sequencer_arb_mode mode, uvm_sequencer #(item) sequencer);
      sequencer.set_arbitration(mode);
      $display("UT: %0t mode %s", $time, mode.name());
      for (int i = 0; i < 6; i++) begin
        automatic mixed_seq seq = mixed_seq::type_id::create($sformatf("s%0d", i));
        seq.kind = i;
        fork
          seq.start(sequencer);
        join_none
      end
      wait fork;
    endtask
    // The second lock request loses its process while it waits.
    task killed(uvm_sequencer #(item) sequencer);
      mixed_seq holder = mixed_seq::type_id::create("holder");
      mixed_seq victim = mixed_seq::type_id::create("victim");
      mixed_seq next = mixed_seq::type_id::create("next");
      process waiting;
      holder.set_sequencer(sequencer);
      victim.set_sequencer(sequencer);
      holder.lock();
      fork
        begin
          waiting = process::self();
          victim.lock();
          $display("UT: the killed request got the lock");
        end
      join_none
      #1 waiting.kill();
      #1 holder.unlock();
      $display("UT: %0t blocked %0d", $time, sequencer.is_blocked(holder));
      next.start(sequencer);
      $display("UT: %0t the next sequence ends", $time);
    endtask
    virtual task run_phase(uvm_phase phase);
      uvm_sequencer_arb_mode mode = mode.first();
      phase.raise_objection(this);
      for (int i = 0; i < 6; i++) begin
        run_mode(mode, sequencers[i]);
        mode = mode.next();
      end
      killed(sequencers[6]);
      phase.drop_objection(this);
    endtask
  endclass

  initial run_test("test");
endmodule
