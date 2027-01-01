// Copyright (c) 2027 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Exercise the fix-mode macros without compiling uvm_pkg. See issues #2 and #3.
`define UVM_REG_BYTENABLE_WIDTH 8
`define UVM_REG_DATA_WIDTH 64
`include "kirima/fix_vreg_region.svh"
`include "kirima/fix_tlm_bus2reg_bytes.svh"

module ral_handle_selects;
  class region_t;
    int XvregX;
  endclass

  class holder;
    region_t region;
    function void set_owner(int id);
      `KIRIMA_UVM_VREG_REGION_OWNER(this.region, id)
    endfunction
  endclass

  class payload;
    int m_length, m_byte_enable_length;
    byte unsigned m_byte_enable[], m_data[];
  endclass

  initial begin
    automatic holder h = new();
    automatic payload gp = new();
    bit [7:0] lanes;
    bit [63:0] data;

    h.set_owner(1);  // No region yet.
    h.region = new();
    h.set_owner(2);
    if (h.region.XvregX != 2) $fatal(1, "missing region owner");

    gp.m_length = 4;
    gp.m_data = new[5];
    foreach (gp.m_data[i]) gp.m_data[i] = byte'(i + 1);
    gp.m_byte_enable_length = 2;
    gp.m_byte_enable = new[2];
    gp.m_byte_enable[0] = '1;
    gp.m_byte_enable[1] = 0;
    `KIRIMA_UVM_TLM_BE_LOOP(gp)
      lanes[i] = bit'(`KIRIMA_UVM_TLM_BE(gp, i));
    `KIRIMA_UVM_TLM_DATA_LOOP(gp)
      data[i*8+:8] = gp.m_data[i];
    if (lanes != 8'h05 || data != 64'h04030201)
      $fatal(1, "lanes %h data %h", lanes, data);
    $display("UT: owner %0d lanes %h data %h", h.region.XvregX, lanes, data);
    $finish;
  end
endmodule
