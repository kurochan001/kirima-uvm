# M3 SEQ ARB-USER-ONE — user arbitration with one available sequence

[日本語](arb-user-one.ja.md) · [Patch 0064](../patches/0064-user-arbitration-one-sequence.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 15.3.2.3 says that with the arbitration mode
`UVM_SEQ_ARB_USER` the sequencer calls `user_priority_arbitration` each time
it arbitrates, even if only one sequence is available. UVM 2020.3.2 returns
the only available sequence before it reaches the user arbitration (group
L095).

In the fix mode, [0064](../patches/0064-user-arbitration-one-sequence.patch)
skips the early returns for one available sequence in the user mode, so
`user_priority_arbitration` is called and its choice is checked as for more
sequences. The other modes are unchanged. Without the macro the official
code is compiled and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The test of the group fails with the official release and the
compatible-mode build, and matched its expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_ARB_USER_ONE`.

In [`sequencer_flow_controls.sv`](sequencer_flow_controls.sv), described in
[PUSH-SQR-DONE](push-sqr-done.md), a sequencer overrides
`user_priority_arbitration` to count its calls and record how many sequences
it was offered. Each sequence sends two items. The official release and the
compatible-mode build printed the same lines:

| Case | Official release | Fix mode |
|---|---|---|
| User mode, one sequence | no call | 2 calls, with 1 sequence each |
| User mode, two sequences | 3 calls, with 2 sequences each | 4 calls: three with 2, the last with 1 |
| FIFO mode, one sequence | no call | the same |

The driver received the same items in the same order in both builds. The
compatible-mode build serves as the reverted change. Verilator 5.054 printed
the same lines as kirimasim for the official release and the fix-mode build.

The full-suite results for 0001 to 0067 are in
[TRY-NEXT-RESET](try-next-reset.md#full-suite).

## Limits

- An override that does not expect a single candidate is now called with
  one.

## Reproduction

Prepare the builds as in [TRY-NEXT-RESET](try-next-reset.md#reproduction).
The commands for `sequencer_flow_controls.sv` are there too.
