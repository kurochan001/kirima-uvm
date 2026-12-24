# M3 RECORD ROOT-NAME — the full name of the first printed object

[日本語](root-name.ja.md) · [Patch 0018](../patches/0018-printer-root-name.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 16.2.5.8 says that `get_root_enabled` of a printer returns
1 until `set_root_enabled` is called, so `print` and `sprint` name the first
object by `get_full_name`. UVM 2020.3.2 starts with 0 and names it by
`get_name` (group L106).

In the fix mode, [0018](../patches/0018-printer-root-name.patch) starts the
setting at 1. Objects other than components and sequence items have the same
full name and leaf name, so only the printed names of components, and of
sequence items that run on a sequencer, change. Without the macro the
official code is compiled and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The test of the group fails with the official release and the
compatible-mode build, where the setting starts at 0 and the first object is
printed by its leaf name. It matched its expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_ROOT_NAME`. The other 25 suite tests
that print objects gave the same results in both modes.

[`root_name_controls.sv`](root_name_controls.sv) prints an object, a
component and a sequence item that has a sequencer, each as the first object,
with a line printer. Built with `-DROOT_NAME_OFFICIAL` it first calls
`set_root_enabled(1)`. The official release and the compatible-mode build
with the define, and the fix-mode build both ways, printed the same lines:

| Printed object | Name |
|---|---|
| An object named `plain` | `plain` |
| A component `child` under `top` | `top.child` |
| A sequence item `routed` of sequence `seq` on sequencer `top.seqr` | `top.seqr.seq.routed` |
| The same item after `set_root_enabled(0)` | `routed` |

The official release without the define prints `child` and `routed`, the
names that the fix mode replaces. A mutation that kept the official default,
0, in the fix mode printed the same leaf names and `root enabled 0`.

Verilator 5.054 printed the same lines as kirimasim: the full names for the
official release with the define and for the fix-mode build without it, and
the leaf names for the official release without the define.

The full-suite results for 0001 to 0020 are in
[COPIER-NAME](copier-name.md#full-suite).

## Limits

- Logs that print components or sequence items with the default printers
  change in the fix mode. Call `set_root_enabled(0)` on the printer, or on
  `uvm_printer::get_default()`, to keep the old names.
- Other tests of the group RECORD expect `flush` to restore the settings of
  printers and other policies. The official release leaves that out on
  purpose, since `sprint` calls `flush` before each top-level print, so a
  setting such as this one would be lost; we left those tests for a
  decision ([work list](../TODO.md#checks-by-task)).

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "a18$mode" \
    patches/000[1-9]-*.patch patches/001[0-8]-*.patch
done
for run in 2020.3.2:-DROOT_NAME_OFFICIAL 2020.3.2-a18compat:-DROOT_NAME_OFFICIAL \
    2020.3.2-a18fix:-DROOT_NAME_OFFICIAL 2020.3.2-a18fix:-DNONE; do
  src="$SUITE/third_party/uvm/${run%%:*}/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=root_name_controls "+incdir+$src" -DUVM_NO_DPI \
    "${run#*:}" "$src/uvm_pkg.sv" checks/root_name_controls.sv | grep '^UT:'
done
```

The full-suite commands for 0001 to 0020 are in
[COPIER-NAME](copier-name.md#reproduction).
