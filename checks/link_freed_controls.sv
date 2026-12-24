// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0028 (LINK-FREED). A database that records nothing
// counts the calls of do_establish_link. The controls link recorders and
// streams while they are open, after closing them, after freeing them, after
// freeing their stream and after flushing an open recorder. After each link
// they print the number of calls and of UVM/TR_DB/BAD_LINK errors, which a
// catcher counts and turns into lines of their own. The link to a freed
// stream comes last.
`include "uvm_macros.svh"
module link_freed_controls;
  import uvm_pkg::*;
  class quiet_recorder extends uvm_recorder;
    function new(string name = "quiet_recorder");
      super.new(name);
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
  class quiet_stream extends uvm_tr_stream;
    function new(string name = "quiet_stream");
      super.new(name);
    endfunction
    protected virtual function uvm_recorder do_open_recorder(string name, time open_time,
                                                             string type_name);
      quiet_recorder r = new(name);
      return r;
    endfunction
  endclass
  class counting_db extends uvm_tr_database;
    int calls;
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
      return s;
    endfunction
    protected virtual function void do_establish_link(uvm_link_base link);
      calls++;
    endfunction
  endclass
  class link_catcher extends uvm_report_catcher;
    int errors;
    function new();
      super.new("link_catcher");
    endfunction
    virtual function action_e catch();
      if (get_id() == "UVM/TR_DB/BAD_LINK" && get_severity() == UVM_ERROR) begin
        errors++;
        $display("UT: error %s", get_message());
        return CAUGHT;
      end
      return THROW;
    endfunction
  endclass
  counting_db db;
  link_catcher catcher;
  task automatic show(string what, uvm_object lhs, uvm_object rhs);
    db.establish_link(uvm_related_link::get_link(lhs, rhs, {what, "_link"}));
    $display("UT: %s calls %0d errors %0d", what, db.calls, catcher.errors);
  endtask
  initial begin
    uvm_tr_stream s1, s2;
    uvm_recorder a, b, c, d;
    db = new("db");
    catcher = new();
    uvm_report_cb::add(null, catcher);
    void'(db.open_db());
    s1 = db.open_stream("s1");
    s2 = db.open_stream("s2");
    a = s1.open_recorder("a");
    b = s1.open_recorder("b");
    c = s2.open_recorder("c");
    d = s1.open_recorder("d");
    show("open", a, b);
    show("streams", s1, s2);
    b.close();
    show("closed", a, b);
    b.free();
    show("freed_rhs", a, b);
    show("freed_lhs", b, a);
    s2.free();
    show("stream_freed_recorder", a, c);
    d.flush();
    show("flushed", d, a);
    show("still_open", a, s1);
    // The official release stops here with a null access.
    show("stream_freed", s1, s2);
  end
endmodule
