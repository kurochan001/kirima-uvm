// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0038 (STREAM-WARN). The controls query a stream that
// was never opened, then open it, query it again, free it and query it once
// more. Each query calls get_db, get_scope and get_stream_type_name twice,
// and a catcher counts the UVM/REC_STR/NO_CFG warnings.
`include "uvm_macros.svh"
module stream_warn_controls;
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
      quiet_stream s = new(name);
      return s;
    endfunction
    protected virtual function void do_establish_link(uvm_link_base link);
    endfunction
  endclass
  class no_cfg_catcher extends uvm_report_catcher;
    int warnings;
    function new();
      super.new("no_cfg_catcher");
    endfunction
    virtual function action_e catch();
      if (get_id() != "UVM/REC_STR/NO_CFG") return THROW;
      warnings++;
      return CAUGHT;
    endfunction
  endclass
  no_cfg_catcher catcher;
  function automatic void query(string what, uvm_tr_stream s);
    int first = catcher.warnings;
    uvm_tr_database db;
    string scope, type_name;
    for (int i = 0; i < 2; i++) begin
      db = s.get_db();
      scope = s.get_scope();
      type_name = s.get_stream_type_name();
    end
    $display("UT: %s warnings %0d db %0d scope '%s' type '%s'", what, catcher.warnings - first,
             db != null, scope, type_name);
  endfunction
  initial begin
    automatic quiet_stream fresh = new("fresh");
    automatic quiet_db db = new();
    uvm_tr_stream opened;
    catcher = new();
    uvm_report_cb::add(null, catcher);
    query("never_opened", fresh);
    void'(db.open_db());
    opened = db.open_stream("opened", "scope", "kind");
    query("opened", opened);
    opened.free();
    query("freed", opened);
  end
endmodule
