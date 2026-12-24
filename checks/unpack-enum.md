# M3 BUILD UNPACK-ENUM — `uvm_unpack_enum` without its type

[日本語](unpack-enum.ja.md) · [Patch 0014](../patches/0014-unpack-enum-type.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 B.2.5.7 gives `` `uvm_unpack_enum `` one argument, `VAR`.
UVM 2020.3.2 also requires `TYPE`, the enumeration type, so a call with `VAR`
alone does not compile (group L147).

In the fix mode, [0014](../patches/0014-unpack-enum-type.patch) makes `TYPE`
optional and does not use it. The macro streams the unpacked bits into `VAR`,
which needs no cast, in the same order as the official cast. Calls that pass
`TYPE`, and `PACKER`, compile as before. The type operator cannot stand in for
`TYPE`: `VAR` is usually a class property, and the type operator does not
accept a property of an object. Without the macro the official definition is
compiled and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The test of the group fails to compile with the official release and the
compatible-mode build, and matched its expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_UNPACK_ENUM`. The other 3 suite tests
that pack or unpack an enumeration with these macros printed the same output
in both modes.

[`unpack_enum_controls.sv`](unpack_enum_controls.sv) packs four enumeration
properties and unpacks them into a second object: a 3-bit value, a 70-bit
four-state value, a signed `int` value and a 3-bit value outside its
enumeration. Built with `-DUNPACK_ENUM_OFFICIAL` it passes `TYPE`, as the
official release requires, and the last call also passes the packer. Built
without the define it passes `VAR` alone. The official release and the
compatible-mode build with the define, and the fix-mode build both ways,
printed the same lines:

| Step | Result |
|---|---|
| Bits packed and unpacked | 112 and 112 |
| Values | 5, `'h2_0000_0000_0000_0001`, -7 and 6 |
| Names of the first three | `SMALL_B`, `WIDE_1` and `INT_1` |

Each of two mutations changed the output: streaming the bits in the other
order changed three of the four values (5 is 101 in binary, the same both
ways), and unpacking one bit less shifted the values
that followed.

Verilator 5.054, with the warning options of the suite's runner, printed the
same lines for the official release with the define and for the fix-mode
build without it.

The full-suite results for 0001 to 0017 are in
[PREDICTOR-NAME](predictor-name.md#full-suite).

## Limits

- The value outside the enumeration is kept, as with the official cast; the
  macro does not check it.
- The recording macros of group L007 still call `` `uvm_record_attribute ``
  with a fourth argument, the recorder, where B.2.3.1 gives three. Calling it
  with three would break user definitions written for the official release,
  which the six fourth-argument controls in the suite check and which pass
  now. A definition written to the standard compiles with the official
  release if it adds an unused fourth parameter. We left this for a decision.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "v14$mode" \
    patches/000[1-9]-*.patch patches/001[0-4]-*.patch
done
for run in 2020.3.2:-DUNPACK_ENUM_OFFICIAL 2020.3.2-v14compat:-DUNPACK_ENUM_OFFICIAL \
    2020.3.2-v14fix:-DUNPACK_ENUM_OFFICIAL 2020.3.2-v14fix:-DNONE; do
  src="$SUITE/third_party/uvm/${run%%:*}/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=unpack_enum_controls "+incdir+$src" -DUVM_NO_DPI \
    "${run#*:}" "$src/uvm_pkg.sv" checks/unpack_enum_controls.sv | grep '^UT:'
done
```

The full-suite commands for 0001 to 0017 are in
[PREDICTOR-NAME](predictor-name.md#reproduction).
