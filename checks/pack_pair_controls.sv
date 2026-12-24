// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0024 (PACK-PAIR). The controls pack an object whose
// first field has UVM_PACK alone, unpack the stream into another object and
// print the counts and the fields. Built with -DPACK_PAIR_OFFICIAL, the first
// field has UVM_PACK | UVM_UNPACK instead, which the official release needs.
// Both should print the same lines.

`include "uvm_macros.svh"

module pack_pair_controls;
  import uvm_pkg::*;

  class packet extends uvm_object;
    bit [7:0] only_pack, both, none;
    bit [15:0] last;
    `uvm_object_utils_begin(packet)
`ifdef PACK_PAIR_OFFICIAL
      `uvm_field_int(only_pack, UVM_PACK | UVM_UNPACK)
`else
      `uvm_field_int(only_pack, UVM_PACK)
`endif
      `uvm_field_int(both, UVM_DEFAULT)
      `uvm_field_int(none, UVM_PACK | UVM_UNPACK | UVM_NOPACK)
      `uvm_field_int(last, UVM_DEFAULT)
    `uvm_object_utils_end
    function new(string name = "packet");
      super.new(name);
    endfunction
  endclass

  initial begin
    automatic packet source = new("source"), target = new("target");
    bit stream[];
    int n_packed, n_unpacked;

    source.only_pack = 'h91; source.both = 'h22; source.none = 'h33; source.last = 'h4455;
    target.only_pack = 'h01; target.both = 'h02; target.none = 'h03; target.last = 'h0004;
    n_packed = source.pack(stream);
    n_unpacked = target.unpack(stream);
    $display("UT: packed %0d unpacked %0d", n_packed, n_unpacked);
    $display("UT: target only_pack %h both %h none %h last %h", target.only_pack, target.both,
             target.none, target.last);
  end
endmodule
