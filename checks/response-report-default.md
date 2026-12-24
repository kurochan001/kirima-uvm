# M3 SEQ RESPONSE-REPORT-DEFAULT — the default of the response queue error reports

[日本語](response-report-default.ja.md) · [Patch 0060](../patches/0060-response-report-default.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 14.2.7.4 and 14.2.7.5 say that a sequence reports an error
by default when its response queue overflows. In UVM 2020.3.2 the bit that
enables the report starts at 0, so an overflow drops the response without a
report until `set_response_queue_error_report_enabled(1)` is called (group
L040).

In the fix mode, [0060](../patches/0060-response-report-default.patch)
makes the bit start at 1. A sequence that calls
`set_response_queue_error_report_enabled(0)` keeps the official behavior.
Without the macro the official code is compiled and each line keeps its
number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The two tests of the group fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_RESPONSE_REPORT_DEFAULT`.

[`response_queue_controls.sv`](response_queue_controls.sv) gives responses
to sequences that are not started, through `put_response`, and prints the
report setting, the depth, the errors and the number of queued responses
after each step. A report catcher counts the errors. The official release
and the compatible-mode build printed the same lines:

| Step | Official release | Fix mode |
|---|---|---|
| A new sequence | reports 0, depth 8 | reports 1, depth 8 |
| Two responses at depth 1 | no error, 1 queued | 1 error, 1 queued |
| The same after `set_response_queue_error_report_enabled(0)` | no error, 1 queued | the same |

The change is the initial value of one bit, and the compatible-mode build
compiles the official one, so it serves as the reverted change. Verilator
5.054 printed the same lines as kirimasim for the official release and the
fix-mode build.

The full-suite results for 0001 to 0067 are in
[TRY-NEXT-RESET](try-next-reset.md#full-suite).

## Limits

- A test whose sequences let the response queue overflow without reading
  the responses now reports one error for each dropped response.

## Reproduction

The commands are in
[RESPONSE-DEPTH-CHECK](response-depth-check.md#reproduction).
