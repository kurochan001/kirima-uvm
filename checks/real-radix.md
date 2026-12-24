# M3 CORE REAL-RADIX — the radix of real fields

[日本語](real-radix.ja.md) · [Patch 0044](../patches/0044-field-real-radix.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 B.2.2 says that the `FLAG` of a field macro selects the
radix, and F.2.1.5 defines `UVM_REAL` as `%g`, `UVM_REAL_DEC` as `%f` and
`UVM_REAL_EXP` as `%e`. UVM 2020.3.2 always prints a `` `uvm_field_real ``
field with `print_real`, which formats the value with `%f`, so `UVM_REAL`
and `UVM_REAL_EXP` have no effect (group L065).

In the fix mode, [0044](../patches/0044-field-real-radix.patch) makes
`` `uvm_field_real `` print a field with `UVM_REAL` or `UVM_REAL_EXP` through
`print_generic`, with the type `real`, the size 64 and the value formatted
with `%g` or `%e`, as `print_real` prints it with `%f`. Fields with
`UVM_REAL_DEC` or no radix still go through `print_real`. Without the macro
the official code is compiled and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The two tests of the group fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_REAL_RADIX`. The other 214 suite
tests that use `` `uvm_field_real `` or a real radix gave the same results
with the builds of 0001 to 0044 in both modes.

[`real_radix_controls.sv`](real_radix_controls.sv) prints an object with two
real fields for each radix flag. A printer keeps the type, size and value of
each element and counts its `print_real` calls. The official release and the
compatible-mode build printed the same lines:

| Field | Official release | Fix mode |
|---|---|---|
| No radix, 1.25 and 125000000 | `1.250000`, `125000000.000000` | the same |
| `UVM_REAL`, 1.25 and 125000000 | `1.250000`, `125000000.000000` | `1.25`, `1.25e+08` |
| `UVM_REAL_DEC`, 1.25 and -3500000000 | `1.250000`, `-3500000000.000000` | the same |
| `UVM_REAL_EXP`, 1.25 and -2.5 | `1.250000`, `-2.500000` | `1.250000e+00`, `-2.500000e+00` |
| `print_real` calls | 8 | 4 |

Every element had the type `real` and the size 64 in all builds.

Verilator 5.054 printed the same lines as kirimasim for the official release
and the fix-mode build.

The full-suite results for 0001 to 0046 are in
[CB-NEXT](cb-next.md#full-suite).

## Limits

- A printer that overrides `print_real` does not see the fields with
  `UVM_REAL` or `UVM_REAL_EXP` in the fix mode; it sees them in
  `print_generic`.
- `` `uvm_print_real `` and `print_real` have no radix argument and still
  print with `%f`.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "c44$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-9]-*.patch patches/004[0-4]-*.patch
done
for lib in 2020.3.2 2020.3.2-c44compat 2020.3.2-c44fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=real_radix_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/real_radix_controls.sv | grep '^UT:'
done
```

The full-suite commands for 0001 to 0046 are in
[CB-NEXT](cb-next.md#reproduction).
