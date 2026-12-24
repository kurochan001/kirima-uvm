// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0012 (DECLS). Built without a define, each step uses the
// declaration of the standard, which only the fix-mode build has. Built with
// -DDECLS_OFFICIAL, each step uses the official declaration that does the
// same work. The fix mode should print the same lines both ways, and the
// official release the same lines with the define.

`include "uvm_macros.svh"

module decls_controls;
  import uvm_pkg::*;

  // get_report_message (6.6.3.10): change the message through the handle
  // and check that the catcher's own accessors see the change.
  class catcher extends uvm_report_catcher;
    string seen;
    function new(string name = "catcher");
      super.new(name);
    endfunction
    virtual function action_e catch();
      if (get_id() != "DECLS") return THROW;
`ifdef DECLS_OFFICIAL
      set_message({get_message(), " changed"});
      seen = $sformatf("same 1 id %s message %s", get_id(), get_message());
`else
      begin
        uvm_report_message msg = get_report_message();
        msg.set_message({msg.get_message(), " changed"});
        seen = $sformatf("same %0d id %s message %s", msg.get_id() == get_id(), get_id(),
                         get_message());
      end
`endif
      return CAUGHT;
    endfunction
  endclass

  // backdoor_read (18.6.7.10): the official release reaches the protected
  // task only from a derived class.
  class memory extends uvm_mem;
    function new(string name = "memory");
      super.new(name, 4, 8);
    endfunction
    task call_backdoor_read(uvm_reg_item rw);
      backdoor_read(rw);
    endtask
  endclass

  class errors extends uvm_report_catcher;
    int count;
    function new(string name = "errors");
      super.new(name);
    endfunction
    virtual function action_e catch();
      if (get_severity() >= UVM_ERROR) begin
        count++;
        return CAUGHT;
      end
      return THROW;
    endfunction
  endclass

  initial begin
    automatic catcher c = new();
    automatic errors e = new("errors");
    automatic uvm_tlm_time t;
    automatic memory m = new();
    automatic uvm_reg_block blk = new("blk");
    automatic uvm_reg_item rw = new("rw");
    automatic uvm_resource #(int) a = new("a"), b = new("b"), top;
    automatic uvm_resource_types::rsrc_q_t q = new();
    automatic uvm_packer packer = new("packer");
    automatic int unsigned words[];

    // set_default_time_resolution (5.6.2.2) and the default of decr (5.6.2.7).
`ifdef DECLS_OFFICIAL
    uvm_tlm_time::set_time_resolution(1.0e-15);
`else
    uvm_tlm_time::set_default_time_resolution(1.0e-15);
`endif
    t = new("t");
    t.incr(5.0004, 1ns);
`ifdef DECLS_OFFICIAL
    t.decr(2, 1ns, 1.0e-9);
`else
    t.decr(2, 1ns);
`endif
    $display("UT: time %0.4f ns", t.get_realtime(1ns));
    uvm_tlm_time::set_time_resolution(1.0e-12);

    uvm_report_cb::add(null, c);
    `uvm_info("DECLS", "caught", UVM_NONE)
    $display("UT: catcher %s", c.seen);
    uvm_report_cb::delete(null, c);

    uvm_report_cb::add(null, e);
    m.configure(blk, "mem");
    blk.add_hdl_path("top");
    blk.lock_model();
    rw.kind = UVM_READ;
    rw.offset = 0;
    rw.value = new[1];
    rw.element = m;
    rw.element_kind = UVM_MEM;
`ifdef DECLS_OFFICIAL
    m.call_backdoor_read(rw);
`else
    m.backdoor_read(rw);
`endif
    $display("UT: backdoor_read status %s errors %0d", rw.status.name(), e.count);
    uvm_report_cb::delete(null, e);

    // `UVM_PACKER_MIN_BITS (B.6.3): the packer holds that many bits.
`ifdef DECLS_OFFICIAL
    $display("UT: packer minimum %0d", 32768);
`else
    $display("UT: packer minimum %0d", `UVM_PACKER_MIN_BITS);
`endif
    words = new[32768 / 32];
    foreach (words[i]) words[i] = i;
    foreach (words[i]) packer.pack_field_int(uvm_integral_t'(words[i]), 32);
    $display("UT: packed %0d bits", packer.get_packed_size());

    // get_highest_precedence (C.3.2.3.10).
    a.precedence = 5;
    b.precedence = 7;
    q.push_back(a);
    q.push_back(b);
`ifdef DECLS_OFFICIAL
    top = uvm_resource #(int)::get_highest_precedence(q);
`else
    top = uvm_resource_db #(int)::get_highest_precedence(q);
`endif
    $display("UT: highest %s", top == null ? "null" : top.get_name());
  end
endmodule
