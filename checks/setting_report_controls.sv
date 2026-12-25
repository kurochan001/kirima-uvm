// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for DEFAULT-SEQ-ERROR and QUIT-COUNT-WARNING. See
// setting-reports.md.
module automatic setting_report_controls;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  class item extends uvm_sequence_item;
    `uvm_object_utils(item)
    function new(string name = "item"); super.new(name); endfunction
  endclass
  class seq extends uvm_sequence #(item);
    `uvm_object_utils(seq)
    function new(string name = "seq"); super.new(name); endfunction
    task body();
      $display("UT: %s runs on %s", get_name(), get_sequencer().get_name());
    endtask
  endclass
  typedef uvm_sequencer #(item) sqr;

  // Logs the reports about default sequences and the quit count.
  class watch extends uvm_report_catcher;
    function new(string name = "watch"); super.new(name); endfunction
    function action_e catch();
      if (get_id() == "PHASESEQ" || get_id() == "NOMAXQUITOVR") begin
        uvm_severity severity = uvm_severity'(get_severity());
        $display("UT: %s [%s] %s", severity.name(), get_id(), get_message());
        return CAUGHT;
      end
      return THROW;
    endfunction
  endclass

  class test extends uvm_test;
    `uvm_component_utils(test)
    sqr s[6];
    function new(string name, uvm_component parent); super.new(name, parent); endfunction
    function void build_phase(uvm_phase phase);
      seq instance_seq = new("instance_seq");
      foreach (s[i]) s[i] = new($sformatf("s%0d", i), this);
      uvm_config_db #(uvm_object_wrapper)::set(this, "s0.main_phase", "default_sequence", seq::get_type());
      uvm_config_db #(uvm_object_wrapper)::set(this, "s1.main_phase", "default_sequence", item::get_type());
      uvm_config_db #(uvm_object_wrapper)::set(this, "s2.main_phase", "default_sequence", null);
      uvm_config_db #(uvm_sequence_base)::set(this, "s3.main_phase", "default_sequence", instance_seq);
      // s4 has no default sequence; the override of s5 creates a sequence.
      uvm_config_db #(uvm_object_wrapper)::set(this, "s5.main_phase", "default_sequence", item::get_type());
      item::type_id::set_inst_override(item::get_type(), "s5", this);
      uvm_factory::get().set_inst_override_by_name("item", "seq", {get_full_name(), ".s5.item"});
    endfunction
    task main_phase(uvm_phase phase);
      phase.raise_objection(this);
      #10;
      phase.drop_objection(this);
    endtask
    function void report_phase(uvm_phase phase);
      uvm_report_server server = uvm_report_server::get_server();
      server.set_max_quit_count(5);
      server.set_max_quit_count(6, 0);
      $display("UT: quit count %0d", server.get_max_quit_count());
      server.set_max_quit_count(7);
      server.set_max_quit_count(8, 1);
      $display("UT: quit count %0d", server.get_max_quit_count());
    endfunction
  endclass

  initial begin
    watch w = new();
    uvm_report_cb::add(null, w);
    run_test("test");
  end
endmodule
