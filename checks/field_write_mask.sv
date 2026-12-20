// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Patch 0002: model one arbitrary byte lane in the enable stream.
// Address selection, data alignment and the adapter are checked separately.
module field_write_mask(
  input logic clk,
  input logic [2:0] byte_offset,
  input logic [5:0] bit_shift,
  input logic [6:0] width,
  input logic [4:0] lane,
  input logic [7:0] stored, incoming
);
  logic [7:0] offset, shift_bits, size_bits, index_byte;
  logic [7:0] first_byte, span, start_bit, end_bit, lane_bit, result_byte;
  logic [7:0] rounded;
  logic valid, enabled, overlaps;
  assign offset = {5'b0, byte_offset};
  assign shift_bits = {2'b0, bit_shift};
  assign size_bits = {1'b0, width};
  assign index_byte = {3'b0, lane};
  assign valid = (size_bits >= 8'd1) && (size_bits <= 8'd64);

  // Integer division by eight and remainder in the patch.
  assign first_byte = offset + {3'b000, shift_bits[7:3]};
  assign rounded = (shift_bits & 8'd7) + size_bits + 8'd7;
  assign span = {3'b000, rounded[7:3]};
  assign enabled = (index_byte >= first_byte) && (index_byte < first_byte + span);
  assign result_byte = enabled ? incoming : stored;

  // Independent reference: intersection of two bit intervals.
  assign start_bit = {offset[4:0], 3'b000} + shift_bits;
  assign end_bit = start_bit + size_bits;
  assign lane_bit = {index_byte[4:0], 3'b000};
  assign overlaps = (lane_bit < end_bit) && (lane_bit + 8'd7 >= start_bit);

  ap_exact: assert property (@(posedge clk) !valid || (enabled == overlaps));
  ap_preserve: assert property (@(posedge clk) !valid || overlaps || (result_byte == stored));
  ap_write: assert property (@(posedge clk) !valid || !overlaps || (result_byte == incoming));
  cp_low_saved: cover property (@(posedge clk) offset == 8'd0 && shift_bits == 8'd8 && size_bits == 8'd8 && index_byte == 8'd0 && !enabled && stored == 8'h5d && incoming == 8'd0);
  cp_high_written: cover property (@(posedge clk) offset == 8'd0 && shift_bits == 8'd8 && size_bits == 8'd8 && index_byte == 8'd1 && enabled && result_byte == 8'h43);
  cp_boundary: cover property (@(posedge clk) offset == 8'd0 && shift_bits == 8'd4 && size_bits == 8'd4 && index_byte == 8'd1 && !enabled);
  cp_crossing: cover property (@(posedge clk) offset == 8'd2 && shift_bits == 8'd7 && size_bits == 8'd2 && index_byte == 8'd3 && enabled);
endmodule
