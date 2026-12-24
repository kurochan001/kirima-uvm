// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0046 (CB-NEXT). Each case uses its own object. The
// controls run get_next past the last callback, add callbacks and call
// get_next again: for an object queue, an empty queue, uvm_callback_iter and,
// last, the typewide queue. They then call get_prev after get_next has run
// past the end: with the same callbacks, after one more callback was added,
// and after the last callback was deleted. They print each returned
// callback, the number of QUEUEGET warnings, and the count of a get_first
// loop, which `uvm_do_callbacks also uses.

`include "uvm_macros.svh"

module cb_next_controls;
  import uvm_pkg::*;

  class cb_t extends uvm_callback;
    function new(string name = "cb_t");
      super.new(name);
    endfunction
  endclass

  class owner extends uvm_object;
    `uvm_object_utils(owner)
    `uvm_register_cb(owner, cb_t)
    function new(string name = "owner");
      super.new(name);
    endfunction
  endclass

  class catcher extends uvm_report_catcher;
    int queueget;
    function new(string name = "catcher");
      super.new(name);
    endfunction
    virtual function action_e catch();
      if (get_id() == "QUEUEGET") begin
        queueget++;
        return CAUGHT;
      end
      return THROW;
    endfunction
  endclass

  typedef uvm_callbacks #(owner, cb_t) cbs;

  string line;

  function automatic void step(cb_t c);
    line = {line, " ", c == null ? "null" : c.get_name()};
  endfunction

  function automatic cb_t mk(string name);
    cb_t c = new(name);
    return c;
  endfunction

  function automatic int count(owner o);
    uvm_callback_iter #(owner, cb_t) it = new(o);
    int n = 0;
    for (cb_t c = it.first(); c != null; c = it.next()) n++;
    return n;
  endfunction

  initial begin
    automatic owner o = new("o"), e = new("e"), i = new("i");
    automatic owner p = new("p"), q = new("q"), r = new("r");
    automatic catcher c = new();
    automatic cb_t r3 = new("r3");
    int itr;

    uvm_report_cb::add(null, c);

    // An object queue: run past the end, add three callbacks, continue.
    cbs::add(o, mk("a"));
    cbs::add(o, mk("b"));
    line = "";
    step(cbs::get_first(itr, o));
    step(cbs::get_next(itr, o));
    step(cbs::get_next(itr, o));
    $display("UT: object walk%s", line);
    cbs::add(o, mk("c"));
    cbs::add(o, mk("d"));
    cbs::add(o, mk("e"));
    line = "";
    step(cbs::get_next(itr, o));
    step(cbs::get_next(itr, o));
    step(cbs::get_next(itr, o));
    $display("UT: object after add%s", line);
    line = "";
    step(cbs::get_first(itr, o));
    repeat (5) step(cbs::get_next(itr, o));
    $display("UT: object restart%s", line);

    // An empty queue: two get_next calls from a zero iterator, add four.
    itr = 0;
    line = "";
    step(cbs::get_next(itr, e));
    step(cbs::get_next(itr, e));
    cbs::add(e, mk("e1"));
    cbs::add(e, mk("e2"));
    cbs::add(e, mk("e3"));
    cbs::add(e, mk("e4"));
    step(cbs::get_next(itr, e));
    step(cbs::get_next(itr, e));
    step(cbs::get_first(itr, e));
    $display("UT: empty then add%s", line);

    // uvm_callback_iter: run past the end, add two, continue.
    begin
      automatic uvm_callback_iter #(owner, cb_t) it = new(i);
      cbs::add(i, mk("i1"));
      line = "";
      step(it.first());
      step(it.next());
      cbs::add(i, mk("i2"));
      cbs::add(i, mk("i3"));
      step(it.next());
      step(it.next());
      step(it.first());
      $display("UT: iter%s", line);
    end

    // get_prev after get_next has run past the end.
    cbs::add(p, mk("p1"));
    cbs::add(p, mk("p2"));
    line = "";
    step(cbs::get_first(itr, p));
    step(cbs::get_next(itr, p));
    step(cbs::get_next(itr, p));
    repeat (4) step(cbs::get_prev(itr, p));
    $display("UT: prev after next%s", line);

    cbs::add(q, mk("q1"));
    cbs::add(q, mk("q2"));
    line = "";
    step(cbs::get_first(itr, q));
    step(cbs::get_next(itr, q));
    step(cbs::get_next(itr, q));
    cbs::add(q, mk("q3"));
    repeat (2) step(cbs::get_prev(itr, q));
    $display("UT: prev after next and add%s", line);

    cbs::add(r, mk("r1"));
    cbs::add(r, mk("r2"));
    cbs::add(r, r3);
    line = "";
    step(cbs::get_first(itr, r));
    repeat (3) step(cbs::get_next(itr, r));
    cbs::delete(r, r3);
    repeat (2) step(cbs::get_prev(itr, r));
    $display("UT: prev after next and delete%s", line);

    $display("UT: QUEUEGET warnings %0d", c.queueget);
    $display("UT: loop counts o %0d e %0d i %0d p %0d q %0d r %0d", count(o), count(e),
             count(i), count(p), count(q), count(r));

    // The typewide queue, last, since typewide callbacks also join the
    // queues of the objects above.
    cbs::add(null, mk("t1"));
    line = "";
    step(cbs::get_first(itr, null));
    step(cbs::get_next(itr, null));
    cbs::add(null, mk("t2"));
    cbs::add(null, mk("t3"));
    step(cbs::get_next(itr, null));
    step(cbs::get_first(itr, null));
    $display("UT: typewide%s", line);
  end
endmodule
