// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for EVENT-WAITERS, GLOB-PLUS, CONFIG-OP and COMPONENT-RENAME.
// Each line starting with "UT:" is one observation.

`include "uvm_macros.svh"

module base_event_controls;
  import uvm_pkg::*;

  // Three processes on one event: wait_trigger, wait_ptrigger and wait_on or
  // wait_off, whichever blocks. The bits of done are set when they return.
  class waits;
    uvm_event#(int) ev;
    process p[3];
    bit [2:0] done;
    bit started_on;

    function new(string name); ev = new(name); endfunction

    task start();
      done = 0;
      started_on = ev.is_on();
      fork
        begin p[0] = process::self(); ev.wait_trigger(); done[0] = 1; end
        begin p[1] = process::self(); #0; ev.wait_ptrigger(); done[1] = 1; end
        begin
          p[2] = process::self();
          if (started_on) ev.wait_off(); else ev.wait_on();
          done[2] = 1;
        end
      join_none
      #1;
    endtask

    function void show(string what);
      $display("UT: event %s: waiters %0d, returned %b", what, ev.get_num_waiters(), done);
    endfunction

    task finish();
      foreach (p[i]) if (!done[i]) p[i].kill();
      #1;
    endtask
  endclass

  task automatic events();
    waits w;
    uvm_event#(int) same = new("same");
    bit returned;
    w = new("off");
    w.start(); w.show("off, blocked");
    w.ev.reset(); #1; w.show("off, reset");
    w.ev.trigger(5); #1; w.show("off, reset, trigger");
    w.finish();
    w = new("wake");
    w.start(); w.ev.reset(1); #1; w.show("off, reset with wakeup");
    w.ev.trigger(5); #1; w.show("off, reset with wakeup, trigger");
    w.finish();
    w = new("on");
    w.ev.trigger(1); #1;
    w.start(); w.show("on, blocked");
    w.ev.trigger(2); #1; w.show("on, trigger");
    w.ev.reset(); #1; w.show("on, trigger, reset");
    w.finish();
    w = new("on_reset");
    w.ev.trigger(1); #1;
    w.start(); w.ev.reset(); #1; w.show("on, reset");
    w.ev.trigger(3); #1; w.show("on, reset, trigger");
    w.finish();
    w = new("cancel");
    w.start(); w.p[0].kill(); w.ev.cancel(); w.show("off, one killed and canceled");
    w.ev.reset(); #1; w.show("off, one canceled, reset");
    w.ev.trigger(3); #1; w.show("off, one canceled, reset, trigger");
    w.finish();
    // A trigger and a reset in the same time step.
    same.trigger(1);
    same.reset();
    fork begin same.wait_ptrigger(); returned = 1; end join_none
    #1;
    $display("UT: event ptrigger after trigger and reset: returned %0d", returned);
    same.trigger(2); #1;
    $display("UT: event ptrigger after the next trigger: returned %0d", returned);
  endtask

  task automatic barriers();
    uvm_barrier b = new("b", 3);
    int passed;
    process killed;
    fork begin b.wait_for(); passed++; end join_none
    #1;
    b.reset(0); #1;
    $display("UT: barrier reset without wakeup: waiters %0d, passed %0d", b.get_num_waiters(),
             passed);
    fork
      begin killed = process::self(); b.wait_for(); passed++; end
      begin b.wait_for(); passed++; end
    join_none
    #1;
    killed.kill();
    b.cancel();
    $display("UT: barrier one of two canceled: waiters %0d, passed %0d", b.get_num_waiters(),
             passed);
    fork
      begin b.wait_for(); passed++; end
      begin b.wait_for(); passed++; end
    join_none
    #1;
    $display("UT: barrier threshold reached: waiters %0d, passed %0d", b.get_num_waiters(), passed);
  endtask

  function automatic void globs();
    string e[15] = '{"a+b", "a+b", "a+b", "+", "+", "a+", "a+", "+a", "a++b", "a++b", "a+*b",
                     "a?b", "a*b", "/a+b/", "/a+b/"};
    string s[15] = '{"ab", "aXb", "a+b", "", "x", "a", "abc", "ba", "aXb", "aXYb", "aXb",
                     "aXb", "ab", "/a+b/", "/aXb/"};
    foreach (e[i])
      $display("UT: glob %s on \"%s\": %0d", e[i], s[i], uvm_is_match(e[i], s[i]));
  endfunction

  class recorded extends uvm_component;
    `uvm_component_utils(recorded)
    function new(string name, uvm_component parent); super.new(name, parent); endfunction
  endclass

  class with_field extends uvm_component;
    int value = 3;
    `uvm_component_utils_begin(with_field)
      `uvm_field_int(value, UVM_DEFAULT)
    `uvm_component_utils_end
    function new(string name, uvm_component parent); super.new(name, parent); endfunction
  endclass

  // Counts the operations and the calls of set_local for the field "value".
  class configured extends with_field;
    int operations, locals;
    bit suppress, skip_super, every_name;
    function new(string name, uvm_component parent); super.new(name, parent); endfunction
    // With every_name, resources of any name are applied, not only those of
    // the registered fields.
    virtual function config_mode_t apply_config_settings_mode();
      return every_name ? config_mode_t'(0) : super.apply_config_settings_mode();
    endfunction
    function bit is_value(uvm_object rsrc);
      is_value = rsrc != null && rsrc.get_name() == "value";
    endfunction
    virtual function void do_execute_op(uvm_field_op op);
      super.do_execute_op(op);
      if (op.get_op_type() == UVM_SET && is_value(op.get_rhs())) begin
        operations++;
        if (suppress) op.disable_user_hook();
      end
    endfunction
    virtual function void set_local(uvm_resource_base rsrc);
      if (is_value(rsrc)) locals++;
      if (!skip_super) super.set_local(rsrc);
    endfunction
    function void show(string what);
      $display("UT: config %s: operations %0d, set_local %0d, value %0d", what, operations,
               locals, value);
      operations = 0; locals = 0; value = 3;
    endfunction
  endclass

  function automatic void configs();
    configured c = new("configured", null);
    uvm_resource#(int) applied = new("value"), direct = new("value");
    applied.write(41);
    uvm_resource_pool::get().set_scope(applied, "configured");
    uvm_config_db#(int)::set(null, "configured", "recording_detail", UVM_FULL);
    c.apply_config_settings(); c.show("with super");
    c.recording_detail = 0;
    c.every_name = 1;
    c.apply_config_settings(); c.show("every name");
    $display("UT: config recording_detail %0d", c.recording_detail);
    c.every_name = 0;
    c.skip_super = 1;
    c.apply_config_settings(); c.show("without super");
    c.skip_super = 0;
    c.suppress = 1;
    c.apply_config_settings(); c.show("hook disabled");
    c.suppress = 0;
    c.apply_config_settings(); c.show("hook enabled again");
    c.set_local(applied); c.show("direct set_local, applied before");
    direct.write(52);
    c.set_local(direct); c.show("direct set_local, another resource");
  endfunction

  // Counts the errors about new names and keeps them out of the log.
  class name_errors extends uvm_report_catcher;
    int errors;
    function new(); super.new("name_errors"); endfunction
    virtual function action_e catch();
      if (get_id() != "INVSTNM") return THROW;
      errors++;
      return CAUGHT;
    endfunction
  endclass

  function automatic void renames();
    uvm_root top = uvm_root::get();
    name_errors errors = new;
    recorded parent = new("parent", null), child = new("child", parent);
    recorded sibling = new("sibling", parent), below = new("below", child);
    uvm_report_handler rh;
    uvm_report_cb::add(null, errors);
    child.set_name("renamed");
    rh = below.get_report_handler();
    $display("UT: rename child: %s, below %s, handler %s, errors %0d", child.get_full_name(),
             below.get_full_name(), rh.get_name(), errors.errors);
    $display("UT: rename child: old name found %0d, new name found %0d, lookup %0d, children %0d",
             parent.has_child("child"), parent.get_child("renamed") == child,
             top.find("parent.renamed.below") == below, parent.get_num_children());
    child.set_name("sibling");
    $display("UT: rename to the name of a sibling: %s, errors %0d", child.get_name(),
             errors.errors);
    child.set_name("");
    $display("UT: rename to an empty name: %s, errors %0d", child.get_name(), errors.errors);
    child.set_name(child.get_name());
    $display("UT: rename to the same name: found %0d, errors %0d",
             parent.get_child(child.get_name()) == child, errors.errors);
    parent.set_name("moved");
    $display("UT: rename the parent: %s, sibling %s, errors %0d", below.get_full_name(),
             sibling.get_full_name(), errors.errors);
    top.set_name("other");
    $display("UT: rename the root: \"%s\", errors %0d", top.get_name(), errors.errors);
    uvm_report_cb::delete(null, errors);
  endfunction

  initial begin
    events();
    barriers();
    globs();
    configs();
    renames();
    $finish;
  end
endmodule
