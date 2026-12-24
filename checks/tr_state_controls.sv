// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0036 (TR-STATE). A transaction goes through accept,
// begin and end twice. At each step the controls print is_active, then call
// disable_recording and enable_recording and print the number of
// UVM/TR/RECORDING errors, which a catcher counts. A second transaction
// records to a stream that counts the recorders it opens and closes; the
// controls disable its recording between begin_tr and end_tr and print
// whether the recorder was closed.
`include "uvm_macros.svh"
module tr_state_controls;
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
  class counting_stream extends uvm_tr_stream;
    int opened;
    quiet_recorder last;
    function new(string name = "counting_stream");
      super.new(name);
    endfunction
    protected virtual function uvm_recorder do_open_recorder(string name, time open_time,
                                                             string type_name);
      last = new(name);
      opened++;
      return last;
    endfunction
  endclass
  class quiet_db extends uvm_tr_database;
    function new(string name = "quiet_db");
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
      counting_stream s = new(name);
      return s;
    endfunction
    protected virtual function void do_establish_link(uvm_link_base link);
    endfunction
  endclass
  class item extends uvm_transaction;
    function new(string name = "item");
      super.new(name);
    endfunction
  endclass
  class recording_catcher extends uvm_report_catcher;
    int errors;
    function new();
      super.new("recording_catcher");
    endfunction
    virtual function action_e catch();
      if (get_id() == "UVM/TR/RECORDING" && get_severity() == UVM_ERROR) begin
        errors++;
        return CAUGHT;
      end
      return THROW;
    endfunction
  endclass
  recording_catcher catcher;
  function automatic void show_step(string what, item tr);
    int errors_before = catcher.errors;
    bit active = tr.is_active();
    tr.disable_recording();
    tr.enable_recording(null);
    $display("UT: %s active %0d errors %0d", what, active, catcher.errors - errors_before);
  endfunction
  initial begin
    automatic item tr = new("tr");
    automatic item rec = new("rec");
    automatic quiet_db db = new();
    counting_stream stream;
    uvm_tr_stream base;
    int handle;
    catcher = new();
    uvm_report_cb::add(null, catcher);
    show_step("fresh", tr);
    #1 tr.accept_tr();
    show_step("accepted", tr);
    #1 handle = tr.begin_tr();
    show_step("begun", tr);
    #1 tr.end_tr();
    show_step("ended", tr);
    #1 tr.accept_tr();
    show_step("accepted_again", tr);
    #1 handle = tr.begin_tr();
    show_step("begun_again", tr);
    #1 tr.end_tr();
    show_step("ended_again", tr);
    void'(db.open_db());
    base = db.open_stream("stream", "scope");
    void'($cast(stream, base));
    rec.enable_recording(base);
    #1 handle = rec.begin_tr();
    rec.disable_recording();
    $display("UT: recording enabled %0d opened %0d", rec.is_recording_enabled(), stream.opened);
    #1 rec.end_tr();
    $display("UT: recorder closed %0d freed %0d", stream.last.is_closed(),
             !stream.last.is_open() && !stream.last.is_closed());
  end
endmodule
