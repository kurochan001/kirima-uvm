# M3 RECORD RECORD-INT — the recorder method of `uvm_record_int`

[日本語](record-int.ja.md) · [Patch 0026](../patches/0026-record-int-field-route.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 B.2.3.2 says that the default `` `uvm_record_int `` passes
the name and value to `` `uvm_record_attribute `` when attributes are
enabled, and otherwise to `uvm_recorder::record_field`. UVM 2020.3.2 calls
`record_field` only for sizes above 64 bits and `record_field_int` for the
others (group L061). The field macros record integral fields through
`` `uvm_record_int ``, so they take the same route.

In the fix mode, [0026](../patches/0026-record-int-field-route.patch) makes
the macro call `record_field` for every size. The text recorder of the
library writes the same line through either method, so only recorders that
implement `do_record_field_int` differently from `do_record_field` see a
change. Without the macro the official code is compiled and each line keeps
its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The two tests of the group fail with the official release and the
compatible-mode build, where a 33-bit value reaches `record_field_int`, and
matched their expected output with `KIRIMA_UVM_FIX_ALL` or
`KIRIMA_UVM_FIX_RECORD_INT`. Apart from the tests of
[ABORT](abort.md) and [SHOW-MAX](show-max.md), the other 406 suite tests
whose source mentions recording gave the same results with the builds of
0001 to 0026 in both modes; 27 of them use constructs that kirimasim does not
support yet.

[`record_int_controls.sv`](record_int_controls.sv) records an object with
integral fields of 8, 33 and 100 bits and one `` `uvm_record_int `` of 16
bits into the text database of the library, through a text recorder that
counts the calls of `do_record_field` and `do_record_field_int`. It prints
the counts and the attribute lines of the database. The official release
offers no other route, so the controls have no define:

| Build | `record_field` | `record_field_int` |
|---|---|---|
| Official release and compatible mode | 1 | 3 |
| Fix mode | 4 | 0 |

All builds wrote the same four attribute lines, from
`NAME:narrow VALUE:5a RADIX:UVM_HEX BITS=8` to
`NAME:direct VALUE:beef RADIX:UVM_HEX BITS=16`. A mutation that kept the
official size test in the fix mode gave the official counts.

Verilator 5.054 printed the same lines as kirimasim for the official
release and for the fix-mode build. The text database closes its file in a
process of its own, so the controls wait and flush before reading it.

The full-suite results for 0001 to 0028 are in
[LINK-FREED](link-freed.md#full-suite).

## Limits

- A recorder that records small values differently in `do_record_field_int`
  receives them in `do_record_field` in the fix mode, as a 4096-bit stream
  with the size.
- The fourth argument of `` `uvm_record_attribute ``, the recorder, is part
  of the open decision on L007 and is unchanged.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root. The controls write
`record_int_controls.log` in the current directory.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "j26$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-6]-*.patch
done
for lib in 2020.3.2 2020.3.2-j26compat 2020.3.2-j26fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=record_int_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/record_int_controls.sv | grep '^UT:'
done
```

The full-suite commands for 0001 to 0028 are in
[LINK-FREED](link-freed.md#reproduction).
