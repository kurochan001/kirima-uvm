// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0025 (PACK-SIZE). Each step packs a value with
// pack_field_int or pack_field at a size, then packs 8'h5a, and prints the
// errors, the packed size and the byte unpacked after the value. Only the
// steps with a size above the limit should differ between the official
// release and the fix mode.

`include "uvm_macros.svh"

module pack_size_controls;
  import uvm_pkg::*;

  class catcher extends uvm_report_catcher;
    string seen;
    int count;
    function new(string name = "catcher");
      super.new(name);
    endfunction
    virtual function action_e catch();
      if (get_severity() != UVM_ERROR) return THROW;
      count++;
      seen = {get_id(), ": ", get_message()};
      return CAUGHT;
    endfunction
  endclass

  catcher c;

  task automatic step(string what, bit wide, int size);
    uvm_packer p = new();
    uvm_bitstream_t big = 0;
    bit [7:0] marker;
    int packed_size;
    big[0] = 1;
    big[`UVM_MAX_STREAMBITS - 1] = 1;
    c.count = 0;
    c.seen = "";
    if (wide) p.pack_field(big, size);
    else p.pack_field_int(64'hfedcba9876543210, size);
    p.pack_field_int(8'h5a, 8);
    packed_size = p.get_packed_size();
    if (wide) void'(p.unpack_field(packed_size - 8));
    else void'(p.unpack_field_int(packed_size - 8));
    marker = p.unpack_field_int(8);
    $display("UT: %s size %0d errors %0d packed %0d marker %h %s", what, size, c.count,
             packed_size, marker, c.seen);
  endtask

  initial begin
    c = new();
    uvm_report_cb::add(null, c);
    step("int", 0, 64);
    step("int", 0, 65);
    step("int", 0, 128);
    step("wide", 1, `UVM_MAX_STREAMBITS);
    step("wide", 1, `UVM_MAX_STREAMBITS + 1);
  end
endmodule
