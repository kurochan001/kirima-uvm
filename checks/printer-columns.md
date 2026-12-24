# M3 RECORD PRINTER-COLUMNS — types and sizes in tree and line printers

[日本語](printer-columns.ja.md) · [Patch 0097](../patches/0097-printer-columns.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 16.2.5.2 and 16.2.5.3 say that a printer prints type names and
sizes unless they are turned off. The constructor of `uvm_tree_printer` in UVM
2020.3.2, which `uvm_line_printer` extends, turns both off (group L013).

In the fix mode, [0097](../patches/0097-printer-columns.patch) leaves them on.
The tree printers that `uvm_resource_pool` uses for its own reports get the
official settings, so `print_resources` and `dump` do not change. Without the
macro the official code is compiled and each line keeps its number.

## Results on 25 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The four tests of the group fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_PRINTER_COLUMNS`.

[`base_policy_controls.sv`](base_policy_controls.sv) prints an object with two
integers and a child. The official release and the compatible-mode build printed
the same lines:

| Printer | Official release | Fix mode |
|---|---|---|
| Tree and line, default | `first: 'h1` | `first: (integral) (32) 'h1` |
| Tree and line, both turned off | `first: 'h1` | the same |
| Table, default | type and size on | the same |
| `print_resources` and `dump` | official text | the same |

The compatible-mode build serves as the reverted change. In mutations of the
fix, leaving out the size or the type setting of the resource reports changed
two lines and one line. Verilator 5.054 printed the same 27 lines as kirimasim
for the official release and for the fix-mode build.

The full-suite results for 0001 to 0100 are in
[CORE-SERVICE-BASE](core-service-base.md#full-suite).

## Limits

- The default output of tree and line printers changes. To get the official
  text, call `set_type_name_enabled(0)` and `set_size_enabled(0)`.

## Reproduction

Prepare the builds as in [CORE-SERVICE-BASE](core-service-base.md#reproduction).
The commands for `base_policy_controls.sv` are there too.
