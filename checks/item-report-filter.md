# M3 SEQ ITEM-REPORT-FILTER — the reports of a sequence item that are not enabled

[日本語](item-report-filter.ja.md) · [Patch 0066](../patches/0066-sequence-item-report-filter.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 14.1.3.3 says that the report methods of
`uvm_sequence_item` return with no action when `uvm_report_enabled` returns
0. 14.1.3.2 says that it returns 0 when the verbosity of the message is above
the configured verbosity. UVM 2020.3.2 checks `uvm_report_enabled` only for
`UVM_INFO`, so warnings, errors and fatal messages above the verbosity limit
of the sequencer of the item still reach `uvm_process_report_message`
(group L091).

In the fix mode, [0066](../patches/0066-sequence-item-report-filter.patch)
makes `uvm_report` check `uvm_report_enabled` for every severity unless
`report_enabled_checked` is 1. The report macros check first and pass 1, so
they are unchanged. Without the macro the official code is compiled and each
line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The test of the group fails with the official release and the
compatible-mode build, and matched its expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_ITEM_REPORT_FILTER`.

In [`seq_item_state_controls.sv`](seq_item_state_controls.sv), described in
[SEQ-DEPTH](seq-depth.md), the sequencer of an item has the verbosity limit
`UVM_NONE`, and a report catcher counts the messages that reach the report
handler. The official release and the compatible-mode build printed the same
lines:

| Calls of the item | Official release | Fix mode |
|---|---|---|
| `uvm_report_*` of the four severities with `UVM_HIGH` | warning, error and fatal | none |
| The same with `UVM_NONE` | all four | the same |
| Warning and error with `UVM_HIGH` and `report_enabled_checked` 1 | both | the same |
| Warning and error for an id with `UVM_NO_ACTION` | both | the same |
| `` `uvm_warning_context `` and `` `uvm_error_context `` | both | the same |

`uvm_report_enabled` of a sequence item compares only the verbosity, as
14.1.3.2 says, so the action `UVM_NO_ACTION` does not stop the messages in
either build. The change is one condition, and the compatible-mode build
compiles the official one, so it serves as the reverted change. Verilator
5.054 printed the same lines as kirimasim for the official release and the
fix-mode build.

The full-suite results for 0001 to 0067 are in
[TRY-NEXT-RESET](try-next-reset.md#full-suite).

## Limits

- `uvm_report_object` keeps the official check, which filters only infos.
  The tests of the group cover only `uvm_sequence_item`.
- A warning, error or fatal message called directly with a verbosity above
  the limit is no longer counted by the report server.

## Reproduction

Prepare the builds as in [TRY-NEXT-RESET](try-next-reset.md#reproduction).
The commands for `seq_item_state_controls.sv` are there too.
