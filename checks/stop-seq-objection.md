# M3 SEQ STOP-SEQ-OBJECTION — the automatic phase objection of stopped sequences

[日本語](stop-seq-objection.ja.md) · [Patch 0062](../patches/0062-stop-sequences-objection.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 15.3.2.14 says that `stop_sequences` kills all sequences
and child sequences on the sequencer, and 14.2.5.12 says that it
effectively calls `kill` of each sequence. `kill` drops the automatic phase
objection of the sequence. UVM 2020.3.2 `stop_sequences` calls
`kill_sequence`, which kills the sequence without dropping that objection,
so the phase cannot end while it remains (group L043).

In the fix mode, [0062](../patches/0062-stop-sequences-objection.patch)
makes `stop_sequences` drop the automatic phase objection of each sequence
that it kills, as `kill` does after the same call. A child killed through
the kill of its parent already drops its own. Without the macro the official
code is compiled and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The two tests of the group fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_STOP_SEQ_OBJECTION`.

In [`stop_seq_objection_controls.sv`](stop_seq_objection_controls.sv)
sequences with the run phase as their starting phase wait in their bodies,
and the controls print the objection count of each sequence before and after
it is stopped. After each case the test drops what is left, so the phase can
end. The official release and the compatible-mode build printed the same
lines:

| Case | Official release | Fix mode |
|---|---|---|
| `stop_sequences`, one sequence | 1, then 1 | 1, then 0 |
| `stop_sequences`, a parent and its child | 1 and 1, then 1 and 0 | 1 and 1, then 0 and 0 |
| `stop_sequences`, no automatic objection | 0, then 0 | the same |
| `kill`, one sequence | 1, then 0 | the same |

No case reported an error, and no sequence wrote after it was stopped. The
compatible-mode build serves as the reverted change. A mutation that dropped
the objection without checking that the sequence uses the automatic
objection was caught: the sequence without one dropped below zero and the
run stopped with the fatal message `OBJTN_ZERO`. Verilator 5.054 printed the
same lines as kirimasim for the official release and the fix-mode build.

The full-suite results for 0001 to 0067 are in
[TRY-NEXT-RESET](try-next-reset.md#full-suite).

## Limits

- A sequence stopped before it raised its automatic objection, in the same
  time slot as its `start`, drops an objection that it never raised, as
  `kill` already does in the official release.

## Reproduction

Prepare the builds as in [TRY-NEXT-RESET](try-next-reset.md#reproduction).

```sh
for lib in 2020.3.2 2020.3.2-v67compat 2020.3.2-v67fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=stop_seq_objection_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/stop_seq_objection_controls.sv | grep '^UT:'
done
```
