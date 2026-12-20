// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// M1 model of the error predicate only. No UVM classes or report server.
// Model the low 20 bits to include UVM_CHECK_FIELDS and all seven operations.
module field_op_flags(input logic clk, input logic [19:0] flags);
  logic [19:0] selected;
  logic single_op, error_a, error_b;
  logic [2:0] count;
  logic multiple;

  assign selected = flags & 20'h00d55;
  // Clearing the lowest set bit leaves zero for exactly one nonzero bit.
  assign single_op = (selected != 20'd0) &&
                     ((selected & (selected - 20'd1)) == 20'd0);
  // Bitwise AND with a one-bit predicate keeps only bit 0 in A.
  assign error_a = selected[0] && !single_op;
  assign error_b = (selected != 20'd0) && !single_op;

  // Independent reference for 5.7.2.2, using raw input bits.
  // COPY, COMPARE, PRINT, RECORD, PACK, UNPACK, SET.
  assign count = 3'd0 + flags[0] + flags[2] + flags[4] + flags[6]
                     + flags[8] + flags[10] + flags[11];
  assign multiple = count >= 3'd2;

  ap_rule: assert property (@(posedge clk) error_b == multiple);
  ap_delta: assert property (@(posedge clk) (error_a != error_b) == (multiple && !flags[0]));
  cp_pack_unpack: cover property (@(posedge clk) flags == 20'h00500 && !error_a && error_b);
  cp_copy_compare: cover property (@(posedge clk) flags == 20'h00005 && error_a && error_b);
  cp_check_fields: cover property (@(posedge clk) flags == 20'h80002 && !error_a && !error_b);
  cp_single: cover property (@(posedge clk) flags == 20'h00800 && !error_a && !error_b);
endmodule
