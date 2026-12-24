# M3 SEQ PUSH-SQR-DONE — the request FIFO of the push sequencer

[日本語](push-sqr-done.ja.md) · [Patch 0063](../patches/0063-push-sequencer-item-done.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 15.6.3.3 says that the `run_phase` of `uvm_push_sequencer`
repeats these steps: arbitrate, let the chosen sequence send its request,
put the item on `req_port`, and let the wait for the item end when `put`
returns. UVM 2020.3.2 selects the item with a peek of its request FIFO and
never takes it out. The next `send_request` finds the FIFO full and reports
the fatal message `SQRSNDREQGNI`, and the loop puts the first item again
(group L019).

In the fix mode, [0063](../patches/0063-push-sequencer-item-done.patch)
takes the item out of the FIFO when `put` returns, as `item_done` of the
pull sequencer does. Without the macro the official code is compiled and
each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The three tests of the group fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_PUSH_SQR_DONE`.

In [`sequencer_flow_controls.sv`](sequencer_flow_controls.sv) a report
catcher records and catches every error and fatal message, so the run goes
on. A sequence sends items with values 1, 2 and 3 through a push sequencer
to a push driver. The official release and the compatible-mode build printed
the same lines:

| Observation | Official release | Fix mode |
|---|---|---|
| Values received by the driver | 1, 1, 1 | 1, 2, 3 |
| Reports | fatal `SQRSNDREQGNI` twice | none |
| Items the sequence finished | 3 | 3 |

The compatible-mode build serves as the reverted change. Verilator 5.054
printed the same lines as kirimasim for the official release and the
fix-mode build.

The full-suite results for 0001 to 0067 are in
[TRY-NEXT-RESET](try-next-reset.md#full-suite).

## Limits

- None known. The push sequencer of the official release cannot send a
  second item without the fatal message.

## Reproduction

Prepare the builds as in [TRY-NEXT-RESET](try-next-reset.md#reproduction).
The commands for `sequencer_flow_controls.sv` are there too.
