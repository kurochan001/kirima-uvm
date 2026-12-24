// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Patch 0120: random calls of pack_field_int and unpack_field_int at every
// alignment, with unknown bits in the values, with sizes that are negative or
// above 64 and around the end of the stream. The output must be the same with
// the library before and after the patch.
module packer_words_controls;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  uvm_packer packer = new("packer");
  bit [63:0] digest;
  int ends[5] = '{1, 2, 9, 32, 64};

  function automatic void mix(bit [63:0] value);
    digest = {digest[56:0], digest[63:57]} ^ value;
  endfunction

  // The whole stream, which also holds both positions.
  function automatic void mix_stream();
    int unsigned words[];
    packer.get_packed_ints(words);
    foreach (words[i]) mix({32'(i), words[i]});
  endfunction

  function automatic uvm_integral_t some_value(int kind);
    uvm_integral_t value = {$urandom, $urandom};
    if (kind % 4 == 1) value[$urandom_range(63)] = 1'bx;
    if (kind % 4 == 2) value[$urandom_range(63)] = 1'bz;
    if (kind % 4 == 3) value = '1;
    return value;
  endfunction

  // Pack count values of random sizes, then unpack them with the same sizes.
  function automatic void batch(int count, int smallest, int largest);
    int sizes[$];
    packer.flush();
    repeat (count) begin
      automatic int size = $urandom_range(largest - smallest) + smallest;
      sizes.push_back(size);
      packer.pack_field_int(some_value($urandom_range(7)), size);
    end
    mix_stream();
    foreach (sizes[i]) mix(packer.unpack_field_int(sizes[i]));
    mix_stream();
  endfunction

  // Start at a distance from the end of the stream, then pack and unpack there.
  function automatic void at_end(int distance, int size);
    int first = $bits(uvm_pack_bitstream_t) - distance;
    packer.flush();
    packer.m_pack_iter = first;
    packer.m_unpack_iter = first;
    packer.pack_field_int(some_value(0), size);
    mix(packer.get_packed_size());
    mix(packer.unpack_field_int(size));
    mix(packer.get_packed_size());
    packer.m_unpack_iter = first - 64;
    mix(packer.unpack_field_int(64));
  endfunction

  initial begin
    for (int size = 1; size <= 64; size++) begin
      packer.flush();
      repeat (70) packer.pack_field_int(some_value($urandom_range(7)), size);
      mix_stream();
      repeat (70) mix(packer.unpack_field_int(size));
    end
    $display("UT: every size at every alignment %h", digest);
    repeat (100) batch(40, 0, 64);
    $display("UT: random sizes %h", digest);
    // A negative size moves the position back, and later values overwrite bits.
    repeat (50) batch(20, -3, 40);
    $display("UT: negative sizes %h", digest);
    for (int distance = 0; distance <= 66; distance++)
      foreach (ends[i]) at_end(distance, ends[i]);
    $display("UT: end of the stream %h", digest);
    // Too many bits: an error, and the value 0.
    packer.flush();
    packer.pack_field_int(64'h5, 3);
    mix(packer.unpack_field_int(9));
    mix(packer.get_packed_size());
    $display("UT: too few bits %h", digest);
    packer.flush();
    packer.pack_field_int('1, 70);
    mix_stream();
    $display("UT: size 70 packs %0d bits %h", packer.get_packed_size(), digest);
    $finish;
  end
endmodule
