# M3 RECORD RADIX-ENABLED — printing values without radix strings

[日本語](radix-enabled.ja.md) · [Patch 0019](../patches/0019-printer-radix-enabled.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 16.2.5.5 says that `print_field` and `print_field_int` of a
printer prepend the radix string, such as `'h`, only when
`get_radix_enabled` returns 1. UVM 2020.3.2 prepends it whatever the
setting, so `set_radix_enabled(0)` has no effect on these methods (group
L104).

In the fix mode, [0019](../patches/0019-printer-radix-enabled.patch) passes
an empty radix string when the setting is 0. With the default setting, 1,
the output is unchanged. Without the macro the official code is compiled and
each line keeps its number. The patch goes after
[0018](root-name.md), which changes the same file.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The test of the group fails with the official release and the
compatible-mode build, where the value keeps its radix string after
`set_radix_enabled(0)`. It matched its expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_RADIX_ENABLED`. Apart from the test
of [ROOT-NAME](root-name.md), the other 31 suite tests that print objects or
fields gave the same results with the builds of 0001 to 0019 in both modes.

[`radix_enabled_controls.sv`](radix_enabled_controls.sv) prints values in
hexadecimal, binary and decimal, a 72-bit value and a value in the default
radix with a line printer: first with the default setting, then without
radix strings, then with them again. Built without a define it uses
`set_radix_enabled`. Built with `-DRADIX_ENABLED_OFFICIAL` it sets each
radix string to `""` and back instead. The official release and the
compatible-mode build with the define, and the fix-mode build both ways,
printed the same lines:

| Step | Printed values |
|---|---|
| Default | `'h2a`, `'b101`, `'d42`, `'h123456789abcdef012`, `'h2a` |
| Radix strings off | `2a`, `101`, `42`, `123456789abcdef012`, `2a` |
| Radix strings on again | The same as the default |

The official release without the define keeps the radix strings in the
second step.

Each of two mutations changed the output: swapping the two branches of the
condition left out the radix strings in the default and last steps and kept
them in the second, and always passing the radix string kept them in the
second step.

Verilator 5.054 printed the same lines as kirimasim: the official release
with the define and the fix-mode build without it left out the radix strings
in the second step, and the official release without the define kept them.

The full-suite results for 0001 to 0020 are in
[COPIER-NAME](copier-name.md#full-suite).

## Limits

- Only `print_field` and `print_field_int` use the setting. The official
  release also has an older helper for UVM 1.2 that already checks it.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "b19$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch
done
for run in 2020.3.2:-DRADIX_ENABLED_OFFICIAL 2020.3.2-b19compat:-DRADIX_ENABLED_OFFICIAL \
    2020.3.2-b19fix:-DRADIX_ENABLED_OFFICIAL 2020.3.2-b19fix:-DNONE; do
  src="$SUITE/third_party/uvm/${run%%:*}/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=radix_enabled_controls "+incdir+$src" \
    -DUVM_NO_DPI "${run#*:}" "$src/uvm_pkg.sv" checks/radix_enabled_controls.sv |
    grep '^UT:'
done
```

The full-suite commands for 0001 to 0020 are in
[COPIER-NAME](copier-name.md#reproduction).
