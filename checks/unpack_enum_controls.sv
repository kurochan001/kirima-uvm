// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Controls for patch 0014 (UNPACK-ENUM). Built with -DUNPACK_ENUM_OFFICIAL,
// the class unpacks each enumeration with `uvm_unpack_enum(VAR, TYPE), as the
// official release requires. Built without it, the class passes VAR alone,
// which needs the fix mode. Both should print the same lines.

`include "uvm_macros.svh"

module unpack_enum_controls;
  import uvm_pkg::*;

  typedef enum bit [2:0] {SMALL_A = 1, SMALL_B = 5} small_e;
  typedef enum logic [69:0] {WIDE_0 = 0, WIDE_1 = 70'h2_0000_0000_0000_0001} wide_e;
  typedef enum {INT_0, INT_1 = -7} int_e;

  class item extends uvm_object;
    small_e s;
    wide_e w;
    int_e i;
    small_e invalid;
    `uvm_object_utils(item)
    function new(string name = "item");
      super.new(name);
    endfunction
    virtual function void do_pack(uvm_packer packer);
      `uvm_pack_enum(s)
      `uvm_pack_enum(w)
      `uvm_pack_enum(i)
      `uvm_pack_enum(invalid)
    endfunction
    virtual function void do_unpack(uvm_packer packer);
`ifdef UNPACK_ENUM_OFFICIAL
      `uvm_unpack_enum(s, small_e)
      `uvm_unpack_enum(w, wide_e)
      `uvm_unpack_enum(i, int_e)
      `uvm_unpack_enum(invalid, small_e, packer)
`else
      `uvm_unpack_enum(s)
      `uvm_unpack_enum(w)
      `uvm_unpack_enum(i)
      `uvm_unpack_enum(invalid, , packer)
`endif
    endfunction
  endclass

  initial begin
    automatic item a = new("a"), b = new("b");
    automatic bit bits[];
    automatic int packed_bits, unpacked_bits;

    a.s = SMALL_B;
    a.w = WIDE_1;
    a.i = INT_1;
    a.invalid = small_e'(3'd6);
    packed_bits = a.pack(bits);
    unpacked_bits = b.unpack(bits);
    $display("UT: packed %0d unpacked %0d", packed_bits, unpacked_bits);
    $display("UT: s %0d w %h i %0d invalid %0d", b.s, b.w, b.i, b.invalid);
    $display("UT: names %s %s %s", b.s.name(), b.w.name(), b.i.name());
  end
endmodule
