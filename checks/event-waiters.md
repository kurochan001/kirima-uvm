# M3 CORE EVENT-WAITERS — processes that wait on a reset event

[日本語](event-waiters.ja.md) · [Patch 0094](../patches/0094-event-waiters.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 10.1.1.2.8 says that `reset` of a `uvm_event` activates the
processes blocked in `wait_trigger` and `wait_ptrigger` only when `wakeup` is
set. 10.1.1.2.10 says that `get_num_waiters` returns the number of processes
waiting on the event. UVM 2020.3.2 replaces the SystemVerilog event at every
reset, so the processes that it does not activate stay blocked forever, and sets
the number of waiters to 0 while they wait (group L078).

In the fix mode, [0094](../patches/0094-event-waiters.patch) keeps the
SystemVerilog event, so the next trigger releases these processes. The event
counts the waiters of `wait_on`, of `wait_off` and of the trigger tasks
separately, and `reset` and `trigger` subtract only those that they release.
`uvm_barrier::cancel` counts down the waiters of the barrier itself. Without the
macro the official code is compiled and each line keeps its number.

## Results on 25 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The test of the group fails with the official release and the compatible-mode
build, and matched its expected output with `KIRIMA_UVM_FIX_ALL` or
`KIRIMA_UVM_FIX_EVENT_WAITERS`.

[`base_event_controls.sv`](base_event_controls.sv) blocks one process in
`wait_trigger`, one in `wait_ptrigger`, and one in `wait_on` or, if the event is
on, in `wait_off`. The official release and the compatible-mode build printed
the same lines:

| Steps | Official release: waiters, returned | Fix mode: waiters, returned |
|---|---|---|
| Event off, `reset` | 0, none | 3, none |
| then `trigger` | 0, only `wait_on` | 0, all three |
| Event off, `reset(1)` | 0, both trigger tasks | 1, both trigger tasks |
| Event on, `trigger` | 0, both trigger tasks | 1, both trigger tasks |
| Event on, `reset` | 0, `wait_off` | 2, `wait_off` |
| then `trigger` | 0, only `wait_off` | 0, all three |
| Event off, one process killed and `cancel`, `reset` | 0, none | 2, none |
| then `trigger` | 0, only `wait_on` | 0, both that were left |

After a trigger and a reset in the same time step, `wait_ptrigger` blocked in
both builds until the next trigger. A process that a barrier reset without
wakeup left behind passed at the next threshold in the fix mode and stayed
blocked in the official release. The compatible-mode build serves as the
reverted change. All six mutations of the fix changed the output: one to four
lines each. Verilator 5.054 printed the same 48 lines as kirimasim for the
fix-mode build. For the official release it differed in five lines, all about
processes that were still waiting: after a reset without wakeup it released more
of them at the next trigger.

The full-suite results for 0001 to 0100 are in
[CORE-SERVICE-BASE](core-service-base.md#full-suite).

## Limits

- `cancel` does not say which process ended. When different kinds of waiters are
  blocked, the count after a later `reset` or `trigger` can include a canceled
  process until the event has released the others.

## Reproduction

Prepare the builds as in [CORE-SERVICE-BASE](core-service-base.md#reproduction).
The commands for `base_event_controls.sv` are there too.
