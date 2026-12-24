# M3 SEQ LOCK-ORDER — the order and time of granted locks

[日本語](lock-order.ja.md) · [Patch 0116](../patches/0116-lock-order.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 14.2.5.5 and 15.3.2.10 say that a lock request is arbitrated
the same as any other request, and that a lock is granted after all previously
granted requests are completed. UVM 2020.3.2 grants a lock at once if no other
lock blocks the sequence, before items that were requested earlier and while the
driver still works on an item (group L042).

In the fix mode, [0116](../patches/0116-lock-order.patch) makes a lock wait
until the item of the last granted request is completed. With
`UVM_SEQ_ARB_FIFO`, the default arbitration, it also waits for the relevant
items that were requested before it. A grab is granted as before. Without the
macro the official code is compiled and each line keeps its number.

## Results on 25 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The two tests of the group fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_LOCK_ORDER`.

[`lock_order_controls.sv`](lock_order_controls.sv) starts up to four sequences
A, B, C and D on sequencers whose driver takes 5 ns for an item, and prints the
times at which locks are granted and items arrive. The official release and the
compatible-mode build printed the same lines. These are some of the scenarios,
with times counted from the start of the first sequence:

| Requests | Official release | Fix mode |
|---|---|---|
| A item, then B lock and item | B locks at 0, B, A | A, B locks at 5, B |
| A item, B lock while the driver works | B locks at 1 | B locks at 5, after A |
| A lock and a child of A locks, B waits with an item | the child locks at once | the same |
| A item, B lock, C grab, while the driver works | B locks at 1, then C | C grabs at 2, B locks after it |
| A waits with an item that is not relevant, B lock | B locks at 1 | the same |
| A item, B lock, no driver | B locks at 1 | B waits |
| The same, and A is killed | B locks at 1 | B locks when A is killed |

A lock that a sequence, or a child that it starts, requests between `start_item`
and `finish_item` does not wait for that item, because the item could not be
sent then. With the other arbitration modes, a lock waited for the current item
but not for earlier requests. The official release and the compatible-mode build
stop in the last scenario, the push sequencer, which needs
[PUSH-SQR-DONE](push-sqr-done.md).

The compatible-mode build serves as the reverted change. Ten mutations of the
fix changed between one and five lines each. Verilator 5.054 printed the same
lines as kirimasim for the official release and for the fix-mode build. The 516
tests of the suite that use sequencers and matched before still match.

The full-suite results for 0001 to 0117 are in
[EVENT-POOL-DEFAULTS](event-pool-defaults.md#full-suite).

## Limits

- With the arbitration modes other than `UVM_SEQ_ARB_FIFO`, a lock has no
  priority to compare, so it is granted before waiting items as in the official
  release.
- If a sequence waits with an item on a sequencer whose driver takes no items, a
  later lock is not granted. Use `grab` to pass waiting items.
- A driver that needs the sequence of the lock to go on before it calls
  `item_done` waits forever.

## Reproduction

Prepare the builds as in
[EVENT-POOL-DEFAULTS](event-pool-defaults.md#reproduction). The commands for
`lock_order_controls.sv` are there too.
