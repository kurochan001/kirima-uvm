// Copyright (c) 2026 The kirima-uvm Authors
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// Patch 0127: random calls of the functions of uvm_packer for arrays, wide
// fields, strings and whole streams, at every alignment, with sizes that end
// inside an element, with sizes that are negative or too large, and around the
// end of the stream. The output must be the same with the library before and
// after the patch, also with other values of UVM_PACKER_MAX_BYTES and
// UVM_MAX_STREAMBITS.
module packer_arrays_controls;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  uvm_packer packer = new("packer");
  bit [63:0] digest;
  int stream_bits = $bits(uvm_pack_bitstream_t);

  function automatic void mix(bit [63:0] value);
    digest = {digest[56:0], digest[63:57]} ^ value;
  endfunction

  // The whole stream, which also holds both positions.
  function automatic void mix_stream();
    uvm_pack_bitstream_t bits;
    packer.m_bits[31:0] = packer.m_pack_iter;
    packer.m_bits[63:32] = packer.m_unpack_iter;
    bits = packer.m_bits;
    for (int i = 0; i < stream_bits; i += 32) mix(bits[i +: 32]);
  endfunction

  function automatic uvm_bitstream_t some_field();
    uvm_bitstream_t value;
    for (int i = 0; i < $bits(value); i += 32) value[i +: 32] = $urandom;
    if ($urandom_range(3) == 0) value[$urandom_range($bits(value) - 1)] = 1'bx;
    if ($urandom_range(3) == 0) value[$urandom_range($bits(value) - 1)] = 1'bz;
    return value;
  endfunction

  function automatic string some_text(int length);
    string text = "";
    repeat (length) text = {text, string'(byte'($urandom_range(255, 1)))};
    return text;
  endfunction

  // Fill the stream with random bits and set both positions.
  function automatic void start(int pack_at, int unpack_at);
    packer.flush();
    for (int i = 0; i < stream_bits; i += 32) packer.m_bits[i +: 32] = $urandom;
    packer.m_pack_iter = pack_at;
    packer.m_unpack_iter = unpack_at;
  endfunction

  // One call that packs, with size bits of an array that has some more.
  function automatic void pack(int kind, int size);
    bit bits[];
    byte bytes[];
    int ints[];
    int room = size > 0 ? size : 40;
    case (kind)
      0: begin
        bits = new[room + $urandom_range(3)];
        foreach (bits[i]) bits[i] = $urandom;
        packer.pack_bits(bits, size);
      end
      1: begin
        bytes = new[(room + 7) / 8 + $urandom_range(2)];
        foreach (bytes[i]) bytes[i] = $urandom;
        packer.pack_bytes(bytes, size);
      end
      2: begin
        ints = new[(room + 31) / 32 + $urandom_range(2)];
        foreach (ints[i]) ints[i] = $urandom;
        packer.pack_ints(ints, size);
      end
      3: packer.pack_field(some_field(), size);
      4: packer.pack_string(some_text(size > 0 ? size / 8 : 0));
    endcase
  endfunction

  // One call that unpacks. The elements after the last bit keep their values.
  function automatic void unpack(int kind, int size);
    bit bits[];
    byte bytes[];
    int ints[];
    uvm_bitstream_t field;
    string text;
    int room = size > 0 ? size : 40;
    case (kind)
      0: begin
        bits = new[room + $urandom_range(3)];
        foreach (bits[i]) bits[i] = $urandom;
        packer.unpack_bits(bits, size);
        foreach (bits[i]) mix(bits[i]);
      end
      1: begin
        bytes = new[(room + 7) / 8 + $urandom_range(2)];
        foreach (bytes[i]) bytes[i] = $urandom;
        packer.unpack_bytes(bytes, size);
        foreach (bytes[i]) mix(bytes[i]);
      end
      2: begin
        ints = new[(room + 31) / 32 + $urandom_range(2)];
        foreach (ints[i]) ints[i] = $urandom;
        packer.unpack_ints(ints, size);
        foreach (ints[i]) mix(ints[i]);
      end
      3: begin
        field = packer.unpack_field(size);
        for (int i = 0; i < $bits(field); i += 32) mix(field[i +: 32]);
        mix($isunknown(field));
      end
      4: begin
        text = packer.unpack_string();
        foreach (text[i]) mix(text[i]);
        mix(text.len());
      end
    endcase
    mix(packer.m_unpack_iter);
  endfunction

  // The stream as an array of each type.
  function automatic void get_streams();
    bit unsigned bits[];
    byte unsigned bytes[];
    int unsigned ints[];
    longint unsigned longints[];
    packer.get_packed_bits(bits);
    packer.get_packed_bytes(bytes);
    packer.get_packed_ints(ints);
    packer.get_packed_longints(longints);
    foreach (bits[i]) mix({32'(i), 31'b0, bits[i]});
    foreach (bytes[i]) mix({32'(i), 24'b0, bytes[i]});
    foreach (ints[i]) mix({32'(i), ints[i]});
    foreach (longints[i]) mix(longints[i]);
    mix(bits.size() + bytes.size() + ints.size() + longints.size());
  endfunction

  // Write a stream of a type with a number of elements. The first 64 bits are
  // the two positions.
  function automatic void set_stream(int kind, int count);
    bit unsigned bits[];
    byte unsigned bytes[];
    int unsigned ints[];
    longint unsigned longints[];
    bit [63:0] positions = {32'd64, 32'(64 + $urandom_range(300))};
    case (kind)
      0: begin
        bits = new[count];
        foreach (bits[i]) bits[i] = i < 64 ? positions[i] : $urandom;
        packer.set_packed_bits(bits);
      end
      1: begin
        bytes = new[count];
        foreach (bytes[i]) bytes[i] = i < 8 ? positions[i*8 +: 8] : $urandom;
        packer.set_packed_bytes(bytes);
      end
      2: begin
        ints = new[count];
        foreach (ints[i]) ints[i] = i < 2 ? positions[i*32 +: 32] : $urandom;
        packer.set_packed_ints(ints);
      end
      3: begin
        longints = new[count];
        foreach (longints[i]) longints[i] = i < 1 ? positions : {$urandom, $urandom};
        packer.set_packed_longints(longints);
      end
    endcase
    mix_stream();
  endfunction

  initial begin
    int first;
    automatic int widths[4] = '{1, 8, 32, 64};
    automatic string names[5] = '{"bits", "bytes", "ints", "field", "string"};
    // Every alignment and every number of bits in the last word.
    for (int kind = 0; kind < 5; kind++) begin
      for (int size = 0; size <= 200; size++) begin
        first = 64 + (size * 37) % 64;
        start(first, first);
        pack(kind, size);
        mix_stream();
        start(first + size + $urandom_range(20), first);
        unpack(kind, size);
        mix_stream();
      end
      $display("UT: %s at every size %h", names[kind], digest);
    end
    // Default size, sizes that are negative, and sizes above the maximum.
    for (int kind = 0; kind < 4; kind++) begin
      start(100, 64);
      pack(kind, -1);
      mix_stream();
      start(1000, 77);
      unpack(kind, -1);
      start(200, 64);
      pack(kind, -5);
      unpack(kind, -5);
      mix_stream();
      $display("UT: %s with negative sizes %h", names[kind], digest);
    end
    begin
      automatic bit bits[] = new[3];
      automatic byte bytes[] = new[3];
      automatic int ints[] = new[3];
      start(400, 64);
      packer.pack_bits(bits, 4);
      packer.pack_bytes(bytes, 25);
      packer.pack_ints(ints, 97);
      packer.unpack_bits(bits, 4);
      packer.unpack_bytes(bytes, 25);
      packer.unpack_ints(ints, 97);
      packer.unpack_bits(bits, 0);
      bits = new[0];
      packer.pack_bits(bits);
      packer.unpack_bits(bits);
      mix_stream();
      $display("UT: sizes above the array %h", digest);
      start(74, 64);
      ints = new[1];
      packer.unpack_ints(ints);
      mix(ints[0]);
      mix(packer.unpack_field(11));
      mix_stream();
      $display("UT: too few bits %h", digest);
    end
    // The field can be as wide as uvm_bitstream_t, and wider than that.
    foreach (widths[i]) begin
      start(70, 70);
      pack(3, $bits(uvm_bitstream_t) - 1 + i);
      mix_stream();
      unpack(3, $bits(uvm_bitstream_t) - 1 + i);
      $display("UT: field of the maximum %0d %h", i - 1, digest);
    end
    // Around the end of the stream, and after it.
    for (int kind = 0; kind < 5; kind++) begin
      for (int distance = -3; distance <= 140; distance++) begin
        first = stream_bits - distance;
        start(first, first);
        pack(kind, 1 + $urandom_range(150));
        mix(packer.m_pack_iter);
        mix_stream();
        start(stream_bits + 200, first);
        unpack(kind, 1 + $urandom_range(150));
      end
      $display("UT: %s at the end of the stream %h", names[kind], digest);
    end
    // Negative positions read zeros and write nothing.
    for (int kind = 0; kind < 5; kind++) begin
      start(-30, -40);
      pack(kind, 90);
      mix_stream();
      start(500, -30);
      unpack(kind, 90);
      $display("UT: %s from a negative position %h", names[kind], digest);
    end
    // Whole streams.
    for (int size = 0; size <= 200; size++) begin
      start(size, 64);
      get_streams();
      mix_stream();
    end
    for (int distance = -70; distance <= 70; distance++) begin
      start(stream_bits + distance, 64);
      get_streams();
    end
    $display("UT: streams that are read %h", digest);
    foreach (widths[i]) begin
      start(64, 64);
      for (int count = 0; count <= 200 / widths[i] + 9; count++) set_stream(i, count);
      for (int more = -9; more <= 9; more++) set_stream(i, stream_bits / widths[i] + more);
      $display("UT: streams of %0d bits that are written %h", widths[i], digest);
    end
    // Random sequences of calls without a new start.
    repeat (40) begin
      packer.flush();
      repeat (25) pack($urandom_range(4), $urandom_range(150));
      get_streams();
      repeat (25) unpack($urandom_range(4), $urandom_range(150));
      mix_stream();
    end
    $display("UT: random calls %h", digest);
    $finish;
  end
endmodule
