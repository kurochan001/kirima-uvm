# M3 RECORD PACK-PAIR — UVM_PACK enables unpacking

[日本語](pack-pair.ja.md) · [Patch 0024](../patches/0024-field-pack-enables-unpack.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 B.2.2 says that the field macros pair packing and
unpacking: `UVM_PACK` enables both, and `UVM_NOPACK` disables both. UVM
2020.3.2 unpacks a field only when its flags include `UVM_UNPACK`, so a field
with `UVM_PACK` alone is packed but not unpacked, and `unpack` reads the rest
of the stream out of step (group L144).

In the fix mode, [0024](../patches/0024-field-pack-enables-unpack.patch)
also runs the unpack operation of a field macro when the flags include
`UVM_PACK`. `UVM_NOPACK` still disables both, and flags that include both,
such as `UVM_DEFAULT` and `UVM_ALL_ON`, are unchanged. Without the macro the
official code is compiled and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The test of the group fails with the official release and the
compatible-mode build, where the field with `UVM_PACK` keeps its old value
and fewer bits are unpacked than packed, and matched its expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_PACK_PAIR`. Apart from a test of
[0001](../patches/0001-field-op-flags.patch), the other 61 suite tests that
use field macros and packing gave the same results with the builds of 0001
to 0024 in both modes.

[`pack_pair_controls.sv`](pack_pair_controls.sv) packs an object with a
field that has `UVM_PACK` alone, a field with `UVM_DEFAULT`, a field with
`UVM_NOPACK` and a last field with `UVM_DEFAULT`, unpacks the stream into an
object with other values and prints the counts and the fields. Built with
`-DPACK_PAIR_OFFICIAL` the first field has `UVM_PACK | UVM_UNPACK` instead.
The official release and the compatible-mode build with the define, and the
fix-mode build both ways, printed the same lines: 36 bits packed and 36
unpacked, and the values of the source in every field but the one with
`UVM_NOPACK`, which kept its own value.

The official release without the define unpacks 28 bits: the first field
keeps its own value, and the next fields take the bits of the fields before
them. A mutation that kept the official flag test in the fix mode printed
the same lines.

Verilator 5.054 printed the same lines as kirimasim for the official release
with the define, for the fix-mode build without it and for the official
release without it.

The full-suite results for 0001 to 0025 are in
[PACK-SIZE](pack-size.md#full-suite).

## Limits

- A field with `UVM_UNPACK` alone is still unpacked but not packed, as in the
  official release. The standard pairs the two only through `UVM_PACK` and
  `UVM_NOPACK`.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "h24$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-4]-*.patch
done
for run in 2020.3.2:-DPACK_PAIR_OFFICIAL 2020.3.2-h24compat:-DPACK_PAIR_OFFICIAL \
    2020.3.2-h24fix:-DPACK_PAIR_OFFICIAL 2020.3.2-h24fix:-DNONE; do
  src="$SUITE/third_party/uvm/${run%%:*}/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=pack_pair_controls "+incdir+$src" -DUVM_NO_DPI \
    "${run#*:}" "$src/uvm_pkg.sv" checks/pack_pair_controls.sv | grep '^UT:'
done
```

The full-suite commands for 0001 to 0025 are in
[PACK-SIZE](pack-size.md#reproduction).
