# Copyright (c) 2026 The kirima-uvm Authors
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

"""Write models that compare the packing of arrays and wide fields of two libraries.

    python3 checks/packer_arrays.py BEFORE_SRC AFTER_SRC NEW_DIR

The loops are cut out of eight functions of src/base/uvm_packer.svh in both
libraries, together with src/kirima/packer_words.svh and packer_arrays.svh of
the second one. The rest of each function has to be the same text in both, or
the script stops. pack_string and the functions for whole streams, get_packed_*
and set_packed_*, are taken with all their statements.

NEW_DIR/word_N.sv is for the two functions of packer_arrays.svh that move one
word. It states for N bits and every position that has 64 bits after it that
they do the same as a loop over the bits. The script checks that they run this
loop at the other positions. The models write its bound as 64 with a condition
inside, because count is at most 64 and some tools want a constant bound.

NEW_DIR/array_N.sv is for arrays, fields and streams of N bits, from 0 to 136.
set_packed_* are in NEW_DIR/fill_N.sv, because some tools do not take their
loops. Each model states that both versions leave the same stream and the same
array. Dynamic arrays and strings become arrays with one element more, which has
to keep its value, and the constant "elements" is their length. The stream of the
packer has 256 bits instead of 32,768, because the functions use the width only
through $bits. The position is N modulo 57. Streams, arrays and values are free.

The macro of the PACK-SIZE fix is taken as empty, as in the compatible mode.
With the fix pack_field returns before its loop for sizes above the maximum.
"""

import re
import sys
from pathlib import Path

WORD_BITS = 136
BITS = 256
SIZES = range(137)

# Function, kind, element type and its bits, and what the function moves.
FUNCTIONS = [
    ("pack_bits", "void", "bit", 1, "write"),
    ("pack_bytes", "void", "byte", 8, "write"),
    ("pack_ints", "void", "int", 32, "write"),
    ("unpack_bits", "void", "bit", 1, "read"),
    ("unpack_bytes", "void", "byte", 8, "read"),
    ("unpack_ints", "void", "int", 32, "read"),
    ("pack_field", "void", None, 0, "field"),
    ("unpack_field", "uvm_bitstream_t", None, 0, "field"),
]


# Functions that are taken as a whole, their element type and its bits.
WHOLE = [
    ("get_packed_bits", "bit", 1),
    ("get_packed_bytes", "byte unsigned", 8),
    ("get_packed_ints", "int unsigned", 32),
    ("get_packed_longints", "longint unsigned", 64),
    ("set_packed_bits", "bit", 1),
    ("set_packed_bytes", "byte unsigned", 8),
    ("set_packed_ints", "int unsigned", 32),
    ("set_packed_longints", "longint unsigned", 64),
    ("pack_string", "byte", 8),
]


def strip(text):
    text = re.sub(r"/\*.*?\*/", "", re.sub(r"//[^\n]*", "", text), flags=re.DOTALL)
    return " ".join(text.split())


def body(src, name, kind):
    """The statements of one function on one line, without comments."""
    text = (src / "base/uvm_packer.svh").read_text(encoding="utf-8")
    found = re.findall(rf"^function {kind} uvm_packer::{name} ?\([^;]*;\n(.*?)^endfunction",
                       text, re.MULTILINE | re.DOTALL)
    if len(found) != 1:
        raise SystemExit(f"{src}: {name} not found")
    # The macro of the PACK-SIZE fix is empty in the compatible mode.
    return re.sub(r"`KIRIMA_UVM_PACKER_SIZE_CHECK\([^)]*\) ", "", strip(found[0]))


def cut(text, pattern, name):
    """The part that matches the pattern, and the text around it."""
    found = list(re.finditer(pattern, text))
    if len(found) != 1:
        raise SystemExit(f"{name}: {len(found)} loops in: {text}")
    rest = text[:found[0].start()] + "@" + text[found[0].end():]
    return found[0].group(), " ".join(rest.replace("int idx_select;", "").split())


BIT_LOOP = r"for \(int i=0; i<size; i\+\+\) begin .*? end"
FAST_FIELD = (r"if \(size <= \$bits\(\w+\)\) for \(int i=0; i<size; i\+=64\) [^;]*;"
              r" else for \(int i=0; i<size; i\+\+\) [^;]*;")


def loops(before, after, name, kind, what):
    old, old_rest = cut(body(before, name, kind), BIT_LOOP, name)
    pattern = FAST_FIELD if what == "field" else r"`KIRIMA_UVM_PACKER_(?:COLLECT|SPREAD)\(.*?, size\)"
    new, new_rest = cut(body(after, name, kind), pattern, name)
    if old_rest != new_rest:
        raise SystemExit(f"{name}: the text around the loops differs\n{old_rest}\n{new_rest}")
    if what == "field":
        slow = old.replace("begin ", "").replace(" end", "")
        if not new.endswith("else " + slow):
            raise SystemExit(f"{name}: the loop for other sizes differs")
    return old, new


def whole(src, name, element):
    """All statements of a function for an array with a fixed length."""
    text = (src / "base/uvm_packer.svh").read_text(encoding="utf-8")
    macro = re.fullmatch(r"([gs]et)_packed_(byte|int|longint)s", name)
    if macro:
        found = re.findall(rf"^`define M__UVM_{macro[1].upper()}_PACKED\(T\) \\\n[^\n]*\n(.*?)^endfunction",
                           text, re.MULTILINE | re.DOTALL)
        if len(found) != 1:
            raise SystemExit(f"{src}: {name} not found")
        text = strip(found[0].replace("\\\n", "\n"))
        text = re.sub(r"\bT\b", macro[2], text).replace(f"{macro[2]} v;", f"{element} v;")
    else:
        text = body(src, name, "void")
    text = re.sub(r"\bstream *= new\[\w+\];", "", text)
    text = re.sub(r"\b(?:stream\.size|value\.len)\(\)", "elements", text)
    text = re.sub(r"foreach ?\((?:stream|value)\[(\w+)\]\)", r"for (int \1 = 0; \1 < elements; \1++)", text)
    # The initial values of the variables of a function.
    text = text.replace("int count;", "int count = 0;")
    if re.search(r"new\[|\.size|\.len|foreach", text):
        raise SystemExit(f"{name}: unexpected use of a dynamic array: {text}")
    return "begin " + text + " end"


def helpers(after, bits):
    """The two word functions, with m_bits as an argument, and all macros."""
    text = (after / "kirima/packer_arrays.svh").read_text(encoding="utf-8")
    text = re.sub(r"^`(?:ifndef|endif).*\n|^`define KIRIMA_UVM_PACKER_ARRAYS_SVH\n|//[^\n]*",
                  "", text, flags=re.MULTILINE)
    cuts = re.findall(r"^local function .*?^endfunction\n", text, re.MULTILINE | re.DOTALL)
    if len(cuts) != 2:
        raise SystemExit("packer_arrays.svh: two functions expected")
    put, get = cuts
    if ("for (int i = 0; i < count; i++) m_bits[first+i] = word[i];" not in strip(put)
            or "for (int i = 0; i < count; i++) kirima_get[i] = m_bits[first+i];" not in strip(get)):
        raise SystemExit("packer_arrays.svh: the loops over the bits differ")
    macros = text.replace(put, "").replace(get, "")
    # A constant bound of the loop: count is at most 64.
    loop, fixed = "for (int i = 0; i < count; i++)", "for (int i = 0; i < 64; i++) if (i < count)"
    put, get = put.replace(loop, fixed), get.replace(loop, fixed)
    words = (after / "kirima/packer_words.svh").read_text(encoding="utf-8")
    macros = re.sub(r"//[^\n]*", "", words) + macros
    stream = f"bit [{bits - 1}:0]"
    put = put.replace("local function void kirima_put(",
                      f"function automatic {stream} kirima_put({stream} given, ")
    put = put.replace("  int count;", f"  int count;\n  {stream} m_bits;\n  m_bits = given;", 1)
    put = put.replace("endfunction", "  return m_bits;\nendfunction")
    get = get.replace("local function bit [63:0] kirima_get(",
                      f"function automatic bit [63:0] kirima_get({stream} m_bits, ")
    return macros, put + get


def calls(text):
    """Calls of the word functions with m_bits as an argument."""
    text = text.replace("kirima_put(", "m_bits = kirima_put(m_bits, ")
    return text.replace("kirima_get(", "kirima_get(m_bits, ")


def word_model(after, size):
    macros, functions = helpers(after, WORD_BITS)
    checks = "".join(f"""
  ap_put_{p}: assert property (@(posedge clk) kirima_put(stream, word, {p}, {size}) == put(stream, word, {p}));
  ap_get_{p}: assert property (@(posedge clk) kirima_get(stream, {p}, {size}) == get(stream, {p}));"""
                     for p in range(WORD_BITS - 63))
    return f"""// Written by checks/packer_arrays.py.
{macros.strip()}
module packer_arrays(input logic clk, input logic [{WORD_BITS - 1}:0] stream, input logic [63:0] word);
{functions}
function automatic bit [{WORD_BITS - 1}:0] put(bit [{WORD_BITS - 1}:0] m_bits, bit [63:0] word, int first);
  for (int i = 0; i < {size}; i++) m_bits[first+i] = word[i];
  return m_bits;
endfunction
function automatic bit [63:0] get(bit [{WORD_BITS - 1}:0] m_bits, int first);
  get = 0;
  for (int i = 0; i < {size}; i++) get[i] = m_bits[first+i];
endfunction
{checks}
endmodule
"""


def array_function(title, loop, name, element, width, what, size):
    """One loop as a function of the stream and the array, both as vectors."""
    count = -(-size // width) if width else 0
    position = "m_pack_iter" if name.startswith("pack") else "m_unpack_iter"
    first = size % 57 + (size if name.startswith("unpack") else 0)
    if what == "field":
        declare = (f"logic [{BITS - 1}:0] value; logic [{BITS - 1}:0] unpack_field;"
                   " value = data; unpack_field = 'b0;")
        result = "unpack_field" if name == "unpack_field" else f"{BITS}'(0)"
    else:
        declare = (f"{element} value [0:{count}]; logic [{BITS - 1}:0] left; left = data;"
                   f" for (int e = 0; e <= {count}; e++) value[e] = data[e * {width} +: {width}];")
        result = "left"
        loop += (f" for (int e = 0; e <= {count}; e++) left[e * {width} +: {width}] = value[e];")
    return f"""
function automatic logic [{2 * BITS - 1}:0] {title}_{name}(bit [{BITS - 1}:0] stream, logic [{BITS - 1}:0] data);
  bit [{BITS - 1}:0] m_bits; int size; int {position}; int idx_select;
  {declare}
  m_bits = stream; size = {size}; {position} = {first}; idx_select = 0;
  {loop}
  return {{{result}, m_bits}};
endfunction"""


def whole_function(title, text, name, element, width, count, size):
    """A whole function of the stream and the array, both as vectors."""
    array = "value" if name == "pack_string" else "stream"
    # The functions that read a stream do not change its position.
    fixed = name.startswith("get")
    position = f"localparam int m_pack_iter = {size};" if fixed else "int m_pack_iter;"
    start = "" if fixed else f" m_pack_iter = {size % 57};"
    return f"""
function automatic logic [{2 * BITS + 63}:0] {title}_{name}(bit [{BITS - 1}:0] bits, logic [{BITS - 1}:0] data);
  bit [{BITS - 1}:0] m_bits; {position} int m_unpack_iter;
  localparam int elements = {count};
  {element} {array} [0:elements]; logic [{BITS - 1}:0] left; left = data;
  for (int e = 0; e <= elements; e++) {array}[e] = data[e * {width} +: {width}];
  m_bits = bits;{start} m_unpack_iter = 64;
  {text}
  for (int e = 0; e <= elements; e++) left[e * {width} +: {width}] = {array}[e];
  return {{m_pack_iter, m_unpack_iter, left, m_bits}};
endfunction"""


def array_model(before, after, size, fill):
    macros, functions = helpers(after, BITS)
    macros = calls(macros).replace("bit [63:0] word;", "bit [63:0] word = 0;")
    macros = macros.replace("ARRAY.size()", "elements")
    # Put the number of bits of a word where it is used, so that it is constant.
    number = "SIZE - i < 64 ? SIZE - i : 64"
    macros = re.sub(r" +int count; \\\n +count = " + re.escape(number) + r"; \\\n", "", macros)
    macros = re.sub(r"\bcount\b", f"({number})", macros)
    parts, checks = [], []
    for name, kind, element, width, what in () if fill else FUNCTIONS:
        old, new = loops(before, after, name, kind, what)
        parts.append(array_function("before", old, name, element, width, what, size))
        parts.append(array_function("after", calls(new), name, element, width, what, size))
        checks.append(f"  ap_{name}: assert property (@(posedge clk)"
                      f" after_{name}(stream, data) == before_{name}(stream, data));")
    for name, element, width in WHOLE:
        if name.startswith("set") != fill:
            continue
        count = -(-size // width)
        if size % width and not name.startswith("get"):
            continue
        for title, src in (("before", before), ("after", after)):
            text = whole(src, name, element)
            parts.append(whole_function(title, calls(text), name, element, width, count, size))
        checks.append(f"  ap_{name}: assert property (@(posedge clk)"
                      f" after_{name}(stream, data) == before_{name}(stream, data));")
    # A constant size lets the tools unroll the loops.
    text = "\n".join(parts).replace(f"int size;", f"localparam int size = {size};")
    text = text.replace(f" size = {size}; m_", " m_")
    return f"""// Written by checks/packer_arrays.py.
{macros.strip()}
module packer_arrays(input logic clk, input logic [{BITS - 1}:0] stream, input logic [{BITS - 1}:0] data);
{functions}{text}
{chr(10).join(checks)}
endmodule
"""


def main():
    if len(sys.argv) != 4:
        raise SystemExit(__doc__)
    before, after, out = Path(sys.argv[1]), Path(sys.argv[2]), Path(sys.argv[3])
    out.mkdir(parents=True)
    for size in range(65):
        (out / f"word_{size}.sv").write_text(word_model(after, size), encoding="utf-8")
    for size in SIZES:
        (out / f"array_{size}.sv").write_text(array_model(before, after, size, False),
                                              encoding="utf-8")
        (out / f"fill_{size}.sv").write_text(array_model(before, after, size, True),
                                             encoding="utf-8")


if __name__ == "__main__":
    main()
