# M3 READ NONE-VERBOSITY — reports that cannot be disabled

[日本語](none-verbosity.ja.md) · [Patch 0111](../patches/0111-none-verbosity.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 F.2.2.4 says that a report with the verbosity `UVM_NONE` is
always printed and that the verbosity setting cannot disable it. In UVM
2020.3.2, `uvm_report` drops such an information message if the verbosity in
effect is negative (group I046).

In the fix mode, [0111](../patches/0111-none-verbosity.patch) issues the
message. `uvm_report_enabled` still compares the two numbers, as 6.3.3.2 says.
Without the macro the official code is compiled and each line keeps its number.

## Results on 25 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The test of the group fails with the official release and the compatible-mode
build, and matched its expected output with `KIRIMA_UVM_FIX_ALL` or
`KIRIMA_UVM_FIX_NONE_VERBOSITY`.

[`base_limit_controls.sv`](base_limit_controls.sv) sends information messages
with the verbosities -1, 0, 1 and 200 to report objects with the levels -100,
-1, 0 and 100. The official release and the compatible-mode build printed the
same lines. The fix mode differed in two of the 20 lines: with the levels -100
and -1, a message with `UVM_NONE` was dropped before and is now issued.
`uvm_report_enabled` returned 0 there in all builds.

The compatible-mode build serves as the reverted change. Issuing messages of
every verbosity up to `UVM_LOW` changed four lines, and issuing those with a
negative verbosity changed one. Verilator 5.054 printed the same 34 lines as
kirimasim for the fix-mode build.

The full-suite results for 0001 to 0117 are in
[EVENT-POOL-DEFAULTS](event-pool-defaults.md#full-suite).

## Limits

- `` `uvm_info `` calls `uvm_report_enabled` first, as B.1.1.1 says, so with a
  negative level it still drops messages with `UVM_NONE`.
- `uvm_report` of sequence items does not change, because the standard says that
  it returns if `uvm_report_enabled` returns 0
  ([ITEM-REPORT-FILTER](item-report-filter.md)).

## Reproduction

Prepare the builds as in
[EVENT-POOL-DEFAULTS](event-pool-defaults.md#reproduction). The commands for
`base_limit_controls.sv` are there too.
