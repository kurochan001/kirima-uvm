// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for CONFIG-FIELD. See config-field.md. The lines that start with
// RE: hold regular expressions, which need DPI.
package config_field_pkg;
  import uvm_pkg::*;
  `include "uvm_macros.svh"
  typedef uvm_config_db #(int) db;

  function automatic string look(uvm_component c, string inst, string field);
    int value = -1;
    return db::get(c, inst, field, value) ? $sformatf("%0d", value) : "none";
  endfunction

  class leaf extends uvm_component;
    int auto1 = -1;
    `uvm_component_utils_begin(leaf)
      `uvm_field_int(auto1, UVM_DEFAULT)
    `uvm_component_utils_end
    function new(string name, uvm_component parent); super.new(name, parent); endfunction
    function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      $display("UT: build a1 %s b1 %s c1 %s auto1 %0d", look(this, "", "a1"), look(this, "", "b1"), look(this, "", "c1"), auto1);
    endfunction
  endclass

  class middle extends uvm_component;
    `uvm_component_utils(middle)
    function new(string name, uvm_component parent); super.new(name, parent); endfunction
    function void build_phase(uvm_phase phase);
      // Settings of a lower level lose, even when they are made later.
      db::set(this, "leaf", "a1", 20);
      db::set(this, "leaf", "b*", 20);
      db::set(this, "leaf", "c*", 20);
      void'(leaf::type_id::create("leaf", this));
    endfunction
  endclass

  class config_field_test extends uvm_test;
    `uvm_component_utils(config_field_test)
    function new(string name, uvm_component parent); super.new(name, parent); endfunction
    function void build_phase(uvm_phase phase);
      db::set(this, "middle.leaf", "a*", 10);
      db::set(this, "middle.leaf", "b1", 10);
      db::set(this, "middle.leaf", "auto*", 10);
      void'(middle::type_id::create("middle", this));
    endfunction
    task run_phase(uvm_phase phase);
      phase.raise_objection(this);
      // After build, the latest setting wins.
      db::set(this, "middle.leaf", "a1", 30);
      $display("UT: run a1 %s a2 %s", look(this, "middle.leaf", "a1"), look(this, "middle.leaf", "a2"));
      db::set(this, "middle.leaf", "a*", 40);
      $display("UT: run a1 %s a2 %s", look(this, "middle.leaf", "a1"), look(this, "middle.leaf", "a2"));
      phase.drop_objection(this);
    endtask
  endclass
endpackage

module automatic config_field_controls;
  import uvm_pkg::*;
  import config_field_pkg::*;

  int woken[string];
  task watch(string inst, string field);
    db::wait_modified(null, inst, field);
    woken[{inst, " ", field}] = 1;
  endtask

  initial begin
    int value, first, second;
    string text;
    process p = process::self();
    db::set(null, "s", "plain", 1);
    // The number that a process draws after a get, without and with a matching expression.
    db::set(null, "s", "limit0", 1);
    p.srandom(1); void'(look(null, "s", "limit0")); first = $urandom;

    db::set(null, "s", "limit*", 5);
    db::set(null, "s", "ch?", 6);
    db::set(null, "s", "n+", 7);
    p.srandom(1); void'(look(null, "s", "limit0")); second = $urandom;
    $display("UT: same random number %0d", first == second);
    $display("UT: limit3 %s limit %s limi %s xlimit3 %s other scope %s", look(null, "s", "limit3"), look(null, "s", "limit"),
             look(null, "s", "limi"), look(null, "s", "xlimit3"), look(null, "t", "limit3"));
    $display("UT: ch1 %s ch12 %s n1 %s n %s", look(null, "s", "ch1"), look(null, "s", "ch12"), look(null, "s", "n1"), look(null, "s", "n"));
    $display("UT: the expression itself %s", look(null, "s", "limit*"));
    text = "none"; void'(uvm_config_db #(string)::get(null, "s", "limit3", text)); $display("UT: other type %s", text);
    $display("UT: exists %0d %0d %0d", db::exists(null, "s", "limit3"), db::exists(null, "s", "limi"), db::exists(null, "s", "plain"));

    // The latest of the settings with the same precedence wins.
    db::set(null, "s", "limit3", 8); $display("UT: name after expression %s", look(null, "s", "limit3"));
    db::set(null, "s", "lim*", 9); $display("UT: second expression %s, limit4 %s", look(null, "s", "limit3"), look(null, "s", "limit4"));
    db::set(null, "s", "limit*", 10); $display("UT: first expression again %s", look(null, "s", "limit3"));
    db::set(null, "s", "limit3", 11); $display("UT: name again %s, limit4 %s", look(null, "s", "limit3"), look(null, "s", "limit4"));

    // Resources from the resource database, and lookups there.
    uvm_resource_db #(int)::set("s", "limit7", 12);
    db::set(null, "s", "limit*", 13);
    $display("UT: resource %s", look(null, "s", "limit7"));
    value = -1; void'(uvm_resource_db #(int)::read_by_name("s", "limit4", value)); $display("UT: resource database %0d", value);

    // Processes that wait for a setting.
    fork
      watch("s", "wait1"); watch("s", "other"); watch("t", "wait1"); watch("s", "wait*");
    join_none
    repeat (3) #0;  // run_test needs time 0
    db::set(null, "s", "wait*", 1);
    repeat (3) #0;
    $display("UT: woken %0d %0d %0d %0d", woken.exists("s wait1"), woken.exists("s other"), woken.exists("t wait1"), woken.exists("s wait*"));
`ifndef UVM_NO_DPI
    db::set(null, "r", "/^limit[0-9]$/", 5);
    db::set(null, "/^r[12]$/", "/^(a|b)$/", 6);
    $display("RE: %s %s %s %s %s", look(null, "r", "limit3"), look(null, "r", "limitx"), look(null, "r1", "a"), look(null, "r3", "a"), look(null, "r2", "ab"));
`endif
    run_test("config_field_test");
  end
endmodule
