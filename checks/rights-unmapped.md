# M3 RAL RIGHTS-UNMAPPED — the access rights in a map without the memory

[日本語](rights-unmapped.ja.md) · [Patch 0071](../patches/0071-rights-unmapped.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 18.6.4.5 says that `uvm_mem::get_rights`, given a map that does
not map the memory, issues a warning and returns `"RW"`. 18.9.1.2.6 says that
`uvm_vreg::get_rights` generates an error in the same case and returns `"RW"`.
UVM 2020.3.2 returns `"RW"` without a message when the memory is mapped in at
most one map, and the virtual register passes the map to the memory, which at
most warns (groups L123 and L135).

In the fix mode, [0071](../patches/0071-rights-unmapped.patch) makes
`uvm_mem::get_rights` look the map up whenever one is given, so a map that does
not hold the memory gives the warning of `get_local_map` and `"RW"`.
`uvm_vreg::get_rights` reports an error and returns `"RW"` when a given map does
not hold its memory. Without the macro the official code is compiled and each
line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The two tests of the two groups fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_RIGHTS_UNMAPPED`.

In [`ral_query_controls.sv`](ral_query_controls.sv), described in
[MEM-LOCATION-OFFSET](mem-location-offset.md), memory `one` is mapped in one
map, memory `two` in a read-write and a read-only map, and memory `deep` in a
submap. The official release and the compatible-mode build printed the same
lines:

| Query | Official release | Fix mode |
|---|---|---|
| `one` with no map and with its map | `RW`, no report | the same |
| `one` with an unrelated map | `RW`, no report | `RW`, 1 warning |
| `two` with its maps and an unrelated map | `RW`, `RO`, `RW`, 1 warning | the same |
| `deep` with the root map and its own map | `RW`, no report | the same |
| Virtual registers with their maps | `RW` and `RO`, no report | the same |
| Virtual register in `one` with an unrelated map | `RW`, no report | `RW`, 1 error |
| Virtual register in `two` with an unrelated map | `RW`, 1 warning | `RW`, 1 error |

The compatible-mode build serves as the reverted change. Two mutations were
caught: with the map check inverted, `one` gave no warning; and without the
return after the error, the virtual registers also warned. A third, which
checked only the maps that hold the memory directly, gave the same lines, since
`get_local_map` finds a parent map without a warning. Verilator 5.054 printed
the same lines as kirimasim for the official release and the fix-mode build.

The full-suite results for 0001 to 0079 are in
[HDL-DEFAULT-INHERIT](hdl-default-inherit.md#full-suite).

## Limits

- The error of a virtual register has no file and line, since a new message
  macro would move the line numbers of the library.

## Reproduction

Prepare the builds as in
[HDL-DEFAULT-INHERIT](hdl-default-inherit.md#reproduction). The commands for
`ral_query_controls.sv` are there too.
