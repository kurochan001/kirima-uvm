# Copyright (c) 2026 The kirima-uvm Authors
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

"""Write models that compare pack_field_int and unpack_field_int of two libraries.

    python3 checks/packer_words.py BEFORE_SRC AFTER_SRC NEW_DIR [SIZE ...]

The bodies of the two functions are cut out of src/base/uvm_packer.svh of both
libraries, together with src/kirima/packer_words.svh of the second one. In the
second library each function copies a word if the size is 0 to 64 and 64 bits of
the stream exist from the position on. Otherwise it runs the loop of the first
library: this script checks that the text of the loop is the same.

NEW_DIR/size_N.sv is for the copies of N bits. It has a stream of 136 bits
instead of 32,768, because the functions use the width only through $bits, and
states for each of the 73 positions that both versions leave the same stream and
position and return the same value. Streams and values are free. The default
sizes are 0 to 64. NEW_DIR/condition.sv states for every position and size that
a word is copied only for these sizes and positions.

The macro of the PACK-SIZE fix is taken as empty, as in the compatible mode.
With the fix the functions return before these statements for sizes above 64.
"""

import re
import sys
from pathlib import Path

BITS = 136


def body(src, name, kind):
    """The statements of one function without comments."""
    text = (src / "base/uvm_packer.svh").read_text(encoding="utf-8")
    found = re.findall(rf"^function {kind} uvm_packer::{name}\([^;]*;\n(.*?)^endfunction",
                       text, re.MULTILINE | re.DOTALL)
    if len(found) != 1:
        raise SystemExit(f"{src}: {name} not found")
    text = re.sub(r"//[^\n]*", "", found[0])
    text = re.sub(r"`KIRIMA_UVM_PACKER_SIZE_CHECK\([^)]*\)", "", text)
    return "\n".join("    " + line.strip() for line in text.splitlines() if line.strip())


def flat(text):
    """The text with single spaces and without the blocks of single statements."""
    return " ".join(text.replace(" begin", "").replace(" end", "").split())


def same_loops(before, after):
    """The loop of the first library follows the else of the second one."""
    for name, kind in (("pack_field_int", "void"), ("unpack_field_int", "uvm_integral_t")):
        loop = re.search(r"for \(int i=0; i<size; i\+\+\) [^;]*;", flat(body(before, name, kind)))
        if "else " + loop.group() not in flat(body(after, name, kind)):
            raise SystemExit(f"{name}: the loop differs")


def functions(name, src):
    pack = body(src, "pack_field_int", "void")
    unpack = body(src, "unpack_field_int", "uvm_integral_t")
    unpack, count = re.subn(r'enough_bits\(size,"integral"\)', "enough", unpack)
    if count != 1:
        raise SystemExit(f"{src}: unpack_field_int does not call enough_bits once")
    return f"""
  function automatic logic [{BITS + 31}:0] {name}_pack(bit [{BITS - 1}:0] stream, int position, logic [63:0] value);
    bit signed [{BITS - 1}:0] m_bits;
    int m_pack_iter;
    m_bits = stream;
    m_pack_iter = position;
{pack}
    return {{m_pack_iter, m_bits}};
  endfunction
  function automatic logic [95:0] {name}_unpack(bit [{BITS - 1}:0] stream, int position, bit enough);
    bit signed [{BITS - 1}:0] m_bits;
    int m_unpack_iter;
    logic [63:0] unpack_field_int;
    m_bits = stream;
    m_unpack_iter = position;
{unpack}
    return {{m_unpack_iter, unpack_field_int}};
  endfunction
"""


def model(before, after, size):
    macros = re.sub(r"//[^\n]*", "", (after / "kirima/packer_words.svh").read_text())
    checks = "".join(f"""
  ap_pack_{p}: assert property (@(posedge clk)
    after_pack(stream, {p}, value) == before_pack(stream, {p}, value));
  ap_unpack_{p}: assert property (@(posedge clk)
    after_unpack(stream, {p}, enough) == before_unpack(stream, {p}, enough));"""
                     for p in range(BITS - 63))
    return f"""// Written by checks/packer_words.py.
{macros.strip()}
module packer_words(
  input logic clk,
  input logic [{BITS - 1}:0] stream,
  input logic [63:0] value,
  input logic enough
);
  localparam int size = {size};
{functions("before", before)}{functions("after", after)}{checks}
endmodule
"""


def condition(after):
    macros = re.sub(r"//[^\n]*", "", (after / "kirima/packer_words.svh").read_text())
    return f"""// Written by checks/packer_words.py.
{macros.strip()}
module packer_words(
  input logic clk,
  input logic signed [31:0] position, size
);
  logic [{BITS - 1}:0] m_bits;
  assign m_bits = '0;
  ap_condition: assert property (@(posedge clk) `KIRIMA_UVM_PACKER_WORD(position, size)
    == (size >= 0 && size < 65 && position >= 0 && position < {BITS - 63}));
endmodule
"""


def main():
    if len(sys.argv) < 4:
        raise SystemExit(__doc__)
    before, after, out = Path(sys.argv[1]), Path(sys.argv[2]), Path(sys.argv[3])
    same_loops(before, after)
    out.mkdir(parents=True)
    (out / "condition.sv").write_text(condition(after), encoding="utf-8")
    for size in [int(s) for s in sys.argv[4:]] or range(65):
        (out / f"size_{size}.sv").write_text(model(before, after, size), encoding="utf-8")


if __name__ == "__main__":
    main()
