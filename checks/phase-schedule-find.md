# M3 READ PHASE-SCHEDULE-FIND — the schedule that find searches

[日本語](phase-schedule-find.ja.md) · [Patch 0115](../patches/0115-phase-schedule-find.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 9.3.1.4.3 and 9.3.1.4.4 say that `find_by_name` and `find`
search only within the schedule and the domain of the phase, unless
`stay_in_scope` is 0. UVM 2020.3.2 searches the whole domain. If two schedules
of a domain contain the same phase, it can return the node of the other schedule
(group I014).

In the fix mode, [0115](../patches/0115-phase-schedule-find.patch) returns the
node in the schedule of the phase, or in the nearest schedule around it that has
one. If no such schedule has one, the methods return a node of another schedule
in the domain as before, because code looks up phases across schedules. Without
the macro the official code is compiled and each line keeps its number.

## Results on 25 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The two tests of the group fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_PHASE_SCHEDULE_FIND`.

[`phase_schedule_controls.sv`](phase_schedule_controls.sv) adds two schedules to
a domain. Both contain the phases `a`, `b` and `c`, and the second also a nested
schedule with `a` and `d`. The official release and the compatible-mode build
printed the same lines. The fix mode changed 13 of the 31 lines, for example:

| Search | Official release | Fix mode |
|---|---|---|
| `a`, `b` and `c` from the second schedule | nodes of the first | nodes of the second |
| `a` from the nested schedule | node of the second | node of the nested one |
| `c` from the nested schedule | node of the first | node of the second |
| `d` from the first schedule | node of the nested one | the same |
| `a` and `c` from the domain | nodes of the first | the same |

A phase added to the second schedule between `a` and `b` was placed after the
`a` of the first schedule before, and after the one of the second now. Searches
of the library phases in the common domain and in the `uvm` domain did not
change.

The compatible-mode build serves as the reverted change. Mutations that search
only forward, that ignore the schedules around a nested one, that ignore
`stay_in_scope` and that accept every schedule changed one, two, nine and eleven
lines. Verilator 5.054 printed the same 31 lines as kirimasim for the fix-mode
build.

The full-suite results for 0001 to 0117 are in
[EVENT-POOL-DEFAULTS](event-pool-defaults.md#full-suite).

## Limits

- The methods still return a node of another schedule if the schedules of the
  phase do not contain the phase. The standard gives null there.
- `is_before`, `is_after` and `jump` search as before. `sync` and `unsync` start
  from a domain, so they find the same nodes as before.

## Reproduction

Prepare the builds as in
[EVENT-POOL-DEFAULTS](event-pool-defaults.md#reproduction). The commands for
`phase_schedule_controls.sv` are there too.
