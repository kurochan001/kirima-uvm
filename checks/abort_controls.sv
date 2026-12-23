// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0003 (ABORT). A fatal report reaches die through the
// report server. Each hook appends to one trace, which the final block prints:
//   C<name>  uvm_component::pre_abort, with the core state checked
//   R<name>  uvm_run_test_callback::pre_abort, with the core state checked
//   S<state> a plain uvm_core_state_callback seeing a state change
// Three run-test callbacks are registered: r1, r2 and r3. r3 is deleted
// before the fatal report. r1 deletes r2 from its pre_abort and calls die
// again, which must return at once. The report server counts the messages
// that the hooks issue, so the summary shows whether report_summarize ran
// after them.
//
// IEEE 1800.2-2020 F.7.3.2 expects the components bottom-up, then r1 alone,
// all in UVM_CORE_PRE_ABORT, and one summary.

`include "uvm_macros.svh"

module abort_controls;
  import uvm_pkg::*;

  string trace[$];
  int unsigned wrong_state;

  function automatic void note(string entry, bit check = 1);
    trace.push_back(entry);
    if (check && get_core_state() != UVM_CORE_PRE_ABORT) wrong_state++;
  endfunction

  class leaf extends uvm_component;
    `uvm_component_utils(leaf)
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
    virtual function void pre_abort();
      note({"C", get_name()});
      `uvm_info("LEAF", "pre_abort", UVM_NONE)
    endfunction
  endclass

  class top_env extends uvm_env;
    leaf a, b;
    `uvm_component_utils(top_env)
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
    function void build_phase(uvm_phase phase);
      a = leaf::type_id::create("a", this);
      b = leaf::type_id::create("b", this);
    endfunction
    virtual function void pre_abort();
      note("Cenv");
    endfunction
  endclass

  class abort_test extends uvm_test;
    top_env env;
    `uvm_component_utils(abort_test)
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
    function void build_phase(uvm_phase phase);
      env = top_env::type_id::create("env", this);
    endfunction
    task run_phase(uvm_phase phase);
      phase.raise_objection(this);
      #1;
      `uvm_fatal("ABORT", "stop here")
      #1;
      trace.push_back("continued");
      phase.drop_objection(this);
    endtask
    virtual function void pre_abort();
      note("Ctest");
    endfunction
  endclass

  class run_cb extends uvm_run_test_callback;
    uvm_run_test_callback victim;
    function new(string name);
      super.new(name);
    endfunction
    virtual function void pre_abort();
      note({"R", get_name()});
      `uvm_info("RUN_CB", get_name(), UVM_NONE)
      if (victim != null) begin
        void'(uvm_run_test_callback::delete(victim));
        uvm_root::get().die();
      end
    endfunction
  endclass

  class state_cb extends uvm_core_state_callback;
    function new(string name);
      super.new(name);
    endfunction
    virtual function void core_state_change(uvm_core_state state, uvm_core_state prev_state);
      if (state inside {UVM_CORE_PRE_ABORT, UVM_CORE_ABORTED}) note({"S", state.name()}, 0);
    endfunction
  endclass

  initial begin
    automatic run_cb r1 = new("r1");
    automatic run_cb r2 = new("r2");
    automatic run_cb r3 = new("r3");
    automatic state_cb s = new("s");
    r1.victim = r2;
    void'(uvm_run_test_callback::add(r1));
    void'(uvm_run_test_callback::add(r2));
    void'(uvm_run_test_callback::add(r3));
    void'(uvm_core_state_callback::add(s));
    void'(uvm_run_test_callback::delete(r3));
    run_test("abort_test");
  end

  final begin
    automatic uvm_report_server server = uvm_report_server::get_server();
    automatic string joined;
    foreach (trace[i]) begin
      if (i > 0) joined = {joined, " "};
      joined = {joined, trace[i]};
    end
    $display("UT: abort trace %s", joined);
    $display("UT: abort wrong_state %0d final %s", wrong_state, get_core_state().name());
    $display("UT: abort infos LEAF %0d RUN_CB %0d", server.get_id_count("LEAF"),
             server.get_id_count("RUN_CB"));
  end
endmodule
