# M3 READ EVENT-CB-MODE — disabled callbacks of events

[日本語](event-cb-mode.ja.md) · [Patch 0103](../patches/0103-event-cb-mode.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 10.7.1.2.2 says that `callback_mode` enables and disables a
callback. In UVM 2020.3.2, `trigger` of a `uvm_event` calls `pre_trigger` and
`post_trigger` of the callbacks added to the event without looking at this mode,
so a disabled callback still runs and can still stop the trigger (group I020).

In the fix mode, [0103](../patches/0103-event-cb-mode.patch) skips a callback
that is disabled when its turn comes. Without the macro the official code is
compiled and each line keeps its number.

## Results on 25 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The test of the group fails with the official release and the compatible-mode
build, and matched its expected output with `KIRIMA_UVM_FIX_ALL` or
`KIRIMA_UVM_FIX_EVENT_CB_MODE`.

[`read_base_controls.sv`](read_base_controls.sv) triggers an event with two
callbacks, `a` and `b`. The official release and the compatible-mode build
printed the same lines:

| Callbacks | Official release | Fix mode |
|---|---|---|
| Both enabled | both run | the same |
| `a` disabled | both run | only `b` runs |
| `a` disabled, its `pre_trigger` returns 1 | trigger stopped | only `b` runs, the event triggers |
| `a` enabled, its `pre_trigger` returns 1 | trigger stopped | the same |
| `a` disables `b` in `pre_trigger` | both run | only `a` runs |

The compatible-mode build serves as the reverted change. A mutation that ignores
the mode changed four lines. Verilator 5.054 printed the same lines as kirimasim
for the official release and for the fix-mode build.

The full-suite results for 0001 to 0110 are in
[PAYLOAD-SETTERS](payload-setters.md#full-suite).

## Reproduction

Prepare the builds as in [PAYLOAD-SETTERS](payload-setters.md#reproduction). The
commands for `read_base_controls.sv` are there too.
