# Copyright (c) 2026 The kirima-uvm Authors
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

"""Write models that compare uvm_oneway_hash of two libraries.

    python3 checks/oneway_hash.py OFFICIAL_SRC PATCHED_SRC NEW_DIR

The body of the function is cut out of src/base/uvm_misc.svh of both
libraries by a fixed pattern: the start value of the CRC, the step for one
byte and the result. The text between these parts, which reads the string,
stops at a zero byte and handles the seed, must be the same in both.

NEW_DIR/oneway_hash_formal.sv states for every CRC, byte and seed that the two
start values, steps and results agree if the patched CRC has the bits of the
official one in reverse order. By induction over the bytes the functions then
agree for strings of every length.

NEW_DIR/oneway_hash_sim.sv puts the same parts together again and compares both
with uvm_oneway_hash of the library that it is compiled with.
"""

import re
import sys
from pathlib import Path

SKELETON = re.compile(
    r"function int unsigned uvm_oneway_hash \( string string_in, int unsigned seed=0 \); "
    r"(?P<declarations>(?:bit [^;=]*; )+)"
    r"if\(!seed\) begin seed = uvm_global_random_seed; end "
    r"uvm_oneway_hash = seed; "
    r"(?P<start>crc1 = [^;]*;) "
    r"for \(int _byte=0; _byte < string_in\.len\(\); _byte\+\+\) begin "
    r"current_byte = string_in\[_byte\]; "
    r"if \(current_byte == 0\) begin break; end "
    r"(?P<step>.*) end "
    r"(?P<result>(?:crc1 = [^;]*; )*uvm_oneway_hash \+= [^;]*;) "
    r"endfunction")


def plain(text):
    """The text without comments and with single spaces."""
    text = re.sub(r"//[^\n]*", "", text)
    return " ".join(text.split())


def parts(src):
    """The parts of the function and the constants that it uses."""
    text = plain((src / "base/uvm_misc.svh").read_text(encoding="utf-8"))
    found = SKELETON.findall(text)
    if len(found) != 1:
        raise SystemExit(f"{src}: uvm_oneway_hash does not have the expected form")
    result = SKELETON.search(text).groupdict()
    result["polynomial"] = re.search(r"parameter UVM_STR_CRC_POLYNOMIAL = [^;]*;", text).group()
    table = src / "kirima/crc32_table.svh"
    result["table"] = ""
    if "KIRIMA_UVM_CRC32_TABLE" in result["step"]:
        result["table"] = re.search(r"localparam bit [^;]*;", plain(table.read_text())).group()
    return result


def functions(name, p):
    """The three parts as functions."""
    own = " ".join(d for d in re.findall(r"bit [^;]*;", p["declarations"])
                   if not re.search(r"\b(crc1|current_byte);", d))
    return f"""
  // The parts of the {name} function.
  function automatic bit [31:0] {name}_start();
    bit [31:0] crc1;
    {p["start"]}
    return crc1;
  endfunction
  function automatic bit [31:0] {name}_step(bit [31:0] crc, bit [7:0] current_byte);
    bit [31:0] crc1;
    {own}
    crc1 = crc;
    {p["step"]}
    return crc1;
  endfunction
  function automatic bit [31:0] {name}_result(bit [31:0] crc, bit [31:0] seed);
    bit [31:0] crc1, uvm_oneway_hash;
    crc1 = crc;
    uvm_oneway_hash = seed;
    {p["result"]}
    return uvm_oneway_hash;
  endfunction
"""


def common(official, patched):
    """The constants and functions of both models."""
    return (f"  {official['polynomial'].replace('parameter', 'localparam')}\n  {patched['table']}\n"
            + functions("official", official) + functions("patched", patched))


def formal(official, patched):
    return f"""// Written by checks/oneway_hash.py.
module oneway_hash_formal(
  input logic clk,
  input logic [31:0] crc, seed,
  input logic [7:0] data
);
{common(official, patched)}
  // The patched CRC has the bits of the official one in reverse order.
  function automatic bit [31:0] mirrored(bit [31:0] value);
    for (int i = 0; i < 32; i++) mirrored[i] = value[31 - i];
  endfunction

  ap_start: assert property (@(posedge clk) patched_start() == mirrored(official_start()));
  ap_step: assert property (@(posedge clk)
    patched_step(mirrored(crc), data) == mirrored(official_step(crc, data)));
  ap_result: assert property (@(posedge clk)
    patched_result(mirrored(crc), seed) == official_result(crc, seed));
  cp_step: cover property (@(posedge clk) official_step(crc, data) == 32'h12345678 && data == 8'h41);
  cp_result: cover property (@(posedge clk) official_result(crc, seed) == 32'h0 && seed != 0);
endmodule
"""


def simulation(official, patched):
    return f"""// Written by checks/oneway_hash.py.
module oneway_hash_sim;
  import uvm_pkg::uvm_oneway_hash;
{common(official, patched)}
  function automatic int unsigned official_hash(string text, int unsigned seed);
    bit [31:0] crc = official_start();
    for (int i = 0; i < text.len(); i++) crc = official_step(crc, text[i]);
    return official_result(crc, seed);
  endfunction
  function automatic int unsigned patched_hash(string text, int unsigned seed);
    bit [31:0] crc = patched_start();
    for (int i = 0; i < text.len(); i++) crc = patched_step(crc, text[i]);
    return patched_result(crc, seed);
  endfunction

  int strings, differences;
  bit [31:0] sum;
  function automatic void compare(string text, int unsigned seed);
    int unsigned value = uvm_oneway_hash(text, seed);
    strings++;
    sum = {{sum[30:0], sum[31]}} ^ value;
    if (value != official_hash(text, seed) || value != patched_hash(text, seed)) differences++;
  endfunction

  initial begin
    // Every string of one byte, then random strings of 0 to 300 bytes.
    for (int i = 1; i < 256; i++) compare(string'(byte'(i)), 32'hffffffff - i);
    for (int i = 0; i < 3000; i++) begin
      automatic string text = "";
      automatic int unsigned length = $urandom_range(i % 10 == 0 ? 300 : 40);
      repeat (length) text = {{text, string'(byte'($urandom_range(255, 1)))}};
      compare(text, $urandom_range(32'hffffffff, 1));
    end
    $display("UT: strings %0d differences %0d sum %h", strings, differences, sum);
    // The seed 0 stands for uvm_global_random_seed.
    $display("UT: seed 0 %0d", uvm_oneway_hash("top.env")
             == official_hash("top.env", uvm_pkg::uvm_global_random_seed));
    $finish;
  end
endmodule
"""


def main():
    if len(sys.argv) != 4:
        raise SystemExit(__doc__)
    official, patched, out = parts(Path(sys.argv[1])), parts(Path(sys.argv[2])), Path(sys.argv[3])
    out.mkdir(parents=True)
    (out / "oneway_hash_formal.sv").write_text(formal(official, patched), encoding="utf-8")
    (out / "oneway_hash_sim.sv").write_text(simulation(official, patched), encoding="utf-8")


if __name__ == "__main__":
    main()
