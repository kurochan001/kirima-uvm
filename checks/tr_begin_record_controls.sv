// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0053 (TR-BEGIN-RECORD). A database, a stream and a
// recorder log what they are asked to do: open a recorder, record an object
// with the payload it has at that moment, link a child to its parent, and
// close. A parent transaction begins with payload 1, a child begins with
// payload 5 under it and ends with 6, and the parent ends with 2. A third
// transaction begins without recording. The controls print the log after
// each step.

`include "uvm_macros.svh"

module tr_begin_record_controls;
  import uvm_pkg::*;

  string events[$];

  class item extends uvm_transaction;
    int payload;
    function new(string name = "item");
      super.new(name);
    endfunction
  endclass

  class log_recorder extends uvm_recorder;
    function new(string name = "log_recorder");
      super.new(name);
    endfunction
    protected virtual function void do_open(uvm_tr_stream stream, time open_time,
                                            string type_name);
      events.push_back("open");
    endfunction
    protected virtual function void do_close(time close_time);
      events.push_back("close");
    endfunction
    protected virtual function void do_free();
    endfunction
    protected virtual function void do_record_object(string name, uvm_object value);
      item it;
      if ($cast(it, value)) events.push_back($sformatf("record %0d", it.payload));
    endfunction
    protected virtual function void do_record_field(string name, uvm_bitstream_t value,
                                                    int size, uvm_radix_enum radix);
    endfunction
    protected virtual function void do_record_field_int(string name, uvm_integral_t value,
                                                        int size, uvm_radix_enum radix);
    endfunction
    protected virtual function void do_record_field_real(string name, real value);
    endfunction
    protected virtual function void do_record_string(string name, string value);
    endfunction
    protected virtual function void do_record_time(string name, time value);
    endfunction
    protected virtual function void do_record_generic(string name, string value,
                                                      string type_name);
    endfunction
  endclass

  class log_stream extends uvm_tr_stream;
    function new(string name = "log_stream");
      super.new(name);
    endfunction
    protected virtual function void do_open(uvm_tr_database db, string scope,
                                            string stream_type_name);
    endfunction
    protected virtual function void do_close();
    endfunction
    protected virtual function void do_free();
    endfunction
    protected virtual function uvm_recorder do_open_recorder(string name, time open_time,
                                                             string type_name);
      log_recorder r = new(name);
      return r;
    endfunction
  endclass

  class log_database extends uvm_tr_database;
    function new(string name = "log_database");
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
      log_stream s = new(name);
      return s;
    endfunction
    protected virtual function void do_establish_link(uvm_link_base link);
      events.push_back("link");
    endfunction
  endclass

  function automatic void show(string step);
    string line = "";
    foreach (events[i]) line = {line, (i == 0) ? "" : ", ", events[i]};
    if (line == "") line = "nothing";
    $display("UT: %s: %s", step, line);
    events.delete();
  endfunction

  initial begin
    automatic log_database db = new();
    automatic item parent = new("parent");
    automatic item child = new("child");
    automatic item plain = new("plain");
    uvm_tr_stream stream;
    int handle;
    void'(db.open_db());
    stream = db.open_stream("main", "top", "");
    parent.enable_recording(stream);
    child.enable_recording(stream);
    #1;
    parent.payload = 1;
    handle = parent.begin_tr();
    show("parent begins");
    child.payload = 5;
    void'(child.begin_tr(0, handle));
    show("child begins");
    #1;
    child.payload = 6;
    child.end_tr();
    show("child ends");
    parent.payload = 2;
    parent.end_tr();
    show("parent ends");
    $display("UT: without recording handle %0d", plain.begin_tr());
    plain.end_tr();
    show("plain begins and ends");
  end
endmodule
