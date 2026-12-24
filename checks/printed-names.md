# M3 TEXT PRINTED-NAMES — two names that the standard prints

[日本語](printed-names.ja.md) · [Patch 0102](../patches/0102-printed-names.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 D.4.3 declares the callback type of report objects as
`uvm_report_db`, and 15.3.2.23 declares `is_auto_enabled_recording_enabled` in
`uvm_sequencer_base`. UVM 2020.3.2 has only `uvm_report_cb` and
`is_auto_item_recording_enabled`, the name that 15.2.1.2.11 uses, so code with
the printed names does not compile (groups I042 and I023).

In the fix mode, [0102](../patches/0102-printed-names.patch) adds the printed
names beside the official ones. The type is the same type as `uvm_report_cb`,
and the method returns the result of `is_auto_item_recording_enabled`. Without
the macro the official code is compiled and each line keeps its number.

## Results on 25 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The two tests of the groups fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_PRINTED_NAMES`.

[`printed_names_controls.sv`](printed_names_controls.sv) uses both names. The
official release and the compatible-mode build rejected it. In the fix-mode
build both methods returned 1 at first and 0 after
`disable_auto_item_recording`. A callback added through `uvm_report_db` caught a
message, and after `uvm_report_cb::delete` removed it, it caught no more.

The compatible-mode build serves as the reverted change. A mutation in which the
new method always returns 1 changed one line. Verilator 5.054 printed the same
three lines as kirimasim for the fix-mode build.

The full-suite results for 0001 to 0110 are in
[PAYLOAD-SETTERS](payload-setters.md#full-suite).

## Limits

- The library itself calls only `is_auto_item_recording_enabled`. Override that
  method to change what the sequencer records; the new method then returns the
  same result.

## Reproduction

Prepare the builds as in [PAYLOAD-SETTERS](payload-setters.md#reproduction). The
commands for `printed_names_controls.sv` are there too.
