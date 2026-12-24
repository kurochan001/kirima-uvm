// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0042 (FIFO-PEEK). The get_ap port of a fifo is connected
// to an analysis fifo that keeps every transaction written to it. The
// controls peek, try_peek and get in turn, with a blocking peek that waits
// for a put, and print the transactions written to get_ap after each step and
// the number of entries left in the fifo.
`include "uvm_macros.svh"
module fifo_peek_controls;
  import uvm_pkg::*;
  uvm_tlm_fifo #(int) fifo;
  uvm_tlm_analysis_fifo #(int) seen;
  function automatic string written();
    string s = "";
    int t;
    while (seen.try_get(t)) s = {s, $sformatf(" %0d", t)};
    return s == "" ? " none" : s;
  endfunction
  initial begin
    int t;
    bit ok;
    fifo = new("fifo", null, 4);
    seen = new("seen", null);
    fifo.get_ap.connect(seen.analysis_export);
    fifo.get_ap.resolve_bindings();
    void'(fifo.try_put(11));
    void'(fifo.try_put(22));
    fifo.peek(t);
    $display("UT: peek %0d written%s used %0d", t, written(), fifo.used());
    ok = fifo.try_peek(t);
    $display("UT: try_peek %0d %0d written%s used %0d", ok, t, written(), fifo.used());
    fifo.get(t);
    $display("UT: get %0d written%s used %0d", t, written(), fifo.used());
    ok = fifo.try_get(t);
    $display("UT: try_get %0d %0d written%s used %0d", ok, t, written(), fifo.used());
    ok = fifo.try_peek(t);
    $display("UT: empty_try_peek %0d written%s", ok, written());
    fork
      begin
        #5;
        void'(fifo.try_put(33));
      end
    join_none
    fifo.peek(t);
    $display("UT: waiting_peek %0d at %0t written%s used %0d", t, $time, written(), fifo.used());
  end
endmodule
