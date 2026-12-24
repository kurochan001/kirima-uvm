# M3 RAL REG-FIELD-BY-NAME — finding a field of a register by name

[日本語](reg-field-by-name.ja.md) · [Patch 0069](../patches/0069-register-field-by-name.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 18.4.3.12 says that `uvm_reg::get_field_by_name` finds a field
with the specified name in the register and returns null only if none is found.
UVM 2020.3.2 looks the name up in a registry of full names that `lock_model`
builds, so before the model is locked it warns and returns null for every field
(groups L023 and L057). `uvm_reg_block::get_field_by_name` already looks through
the fields themselves.

In the fix mode, [0069](../patches/0069-register-field-by-name.patch) makes
`get_field_by_name` look through the fields of the register first, comparing the
name as written, and then fall back to the registry. Without the macro the
official code is compiled and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The four tests of the two groups fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_REG_FIELD_BY_NAME`.

In [`ral_query_controls.sv`](ral_query_controls.sv), described in
[MEM-LOCATION-OFFSET](mem-location-offset.md), register `a` has fields `lo` and
`hi`, and register `b` has fields `lo` and `Lo`. The official release and the
compatible-mode build printed the same lines:

| Lookup | Official release | Fix mode |
|---|---|---|
| The four fields before the lock | null, 4 warnings | each field, no warning |
| `LO` in `a` before the lock | null, 1 warning | the same |
| The fields after the lock, and `hi` in `b` | each field; null and 1 warning for `hi` | the same |

The compatible-mode build serves as the reverted change. A mutation that
compared the names without case was caught: `Lo` in `b` returned `lo`, and `LO`
in `a` returned `lo` without a warning. Verilator 5.054 printed the same lines
as kirimasim for the official release and the fix-mode build.

The full-suite results for 0001 to 0079 are in
[HDL-DEFAULT-INHERIT](hdl-default-inherit.md#full-suite).

## Limits

- None known.

## Reproduction

Prepare the builds as in
[HDL-DEFAULT-INHERIT](hdl-default-inherit.md#reproduction). The commands for
`ral_query_controls.sv` are there too.
