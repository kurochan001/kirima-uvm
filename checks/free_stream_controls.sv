// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0041 (FREE-STREAM). A component gets two streams from a
// database that counts the streams it opens. The controls free one stream,
// get both again, free a stream that the component does not hold, and print
// whether each stream is new, whether it is still open and the number of
// opened streams.
`include "uvm_macros.svh"
module free_stream_controls;
  import uvm_pkg::*;
  class quiet_stream extends uvm_tr_stream;
    function new(string name = "quiet_stream");
      super.new(name);
    endfunction
    protected virtual function uvm_recorder do_open_recorder(string name, time open_time,
                                                             string type_name);
      return null;
    endfunction
  endclass
  class counting_db extends uvm_tr_database;
    int opened;
    function new(string name = "counting_db");
      super.new(name);
    endfunction
    protected virtual function bit do_open_db();
      return 1;
    endfunction
    protected virtual function bit do_close_db();
      return 1;
    endfunction
    protected virtual function uvm_tr_stream do_open_stream(string name, string scope,
                                                            string type_name);
      quiet_stream s = new(name);
      opened++;
      return s;
    endfunction
    protected virtual function void do_establish_link(uvm_link_base link);
    endfunction
  endclass
  class holder extends uvm_component;
    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction
  endclass
  initial begin
    automatic holder h = new("h", null);
    automatic counting_db db = new();
    automatic uvm_tr_stream outsider;
    uvm_tr_stream main, side, main_again, side_again;
    void'(db.open_db());
    h.set_tr_database(db);
    main = h.get_tr_stream("main", "packet");
    side = h.get_tr_stream("side", "packet");
    $display("UT: first opened %0d", db.opened);
    h.free_tr_stream(main);
    main_again = h.get_tr_stream("main", "packet");
    side_again = h.get_tr_stream("side", "packet");
    $display("UT: after_free main_new %0d main_freed %0d side_same %0d opened %0d",
             main_again != main, !main.is_open() && !main.is_closed(), side_again == side,
             db.opened);
    outsider = db.open_stream("main", "elsewhere", "packet");
    h.free_tr_stream(outsider);
    $display("UT: outsider kept %0d cached_same %0d opened %0d", outsider.is_open(),
             h.get_tr_stream("main", "packet") == main_again, db.opened);
  end
endmodule
