# M3 CORE PHASE-READY-LIMIT — the default limit of ready_to_end iterations

[日本語](phase-ready-limit.ja.md) · [Patch 0048](../patches/0048-core-phase-ready-limit.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 F.4.1.4.10 and F.4.1.4.11 say that
`set_phase_max_ready_to_end` and `get_phase_max_ready_to_end` of the core
service set and get the default maximum number of `ready_to_end` iterations
for all phases, which 9.3.1.3.5 sets to 20. UVM 2020.3.2 has two separate
values: the default core service keeps its own, which no phase reads, and
each phase copies the default of `uvm_phase` when it is created. The first
call of `uvm_coreservice_t::get` creates the UVM schedule, so its phases keep
20 whichever default is changed afterwards (group L063).

In the fix mode, [0048](../patches/0048-core-phase-ready-limit.patch) makes
the default core service set and return the default of `uvm_phase`, so both
name one value. A phase returns the current default from
`get_max_ready_to_end_iterations` until `set_max_ready_to_end_iterations`
gives it its own limit. Without the macro the official code is compiled and
each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The two tests of the group fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_PHASE_READY_LIMIT`. The other 220
suite tests that use `ready_to_end` or its limits gave the same results with
the builds of 0001 to 0048 in both modes.

[`phase_ready_limit_controls.sv`](phase_ready_limit_controls.sv) changes the
default through the core service and then through `uvm_phase`, and prints the
values after each change. A test then raises an objection in each
`phase_ready_to_end` of the main phase with a default of 4. The official
release and the compatible-mode build printed the same lines:

| After | Official release: core service, `uvm_phase` default, main node, new phase, own limit | Fix mode |
|---|---|---|
| Start | 20, 20, 20, 20, 2 | the same |
| Core service set to 5 | 5, 20, 20, 20, 2 | 5, 5, 5, 5, 2 |
| `uvm_phase` default set to 8 | 5, 8, 20, 8, 2 | 8, 8, 8, 8, 2 |
| Both set to 4 | 4, 4, 20, 4, 2 | 4, 4, 4, 4, 2 |
| `phase_ready_to_end` calls of the main phase in `run_test` | 20 | 4 |

We also made two changes to the fix-mode macros. Without the mark that
`set_max_ready_to_end_iterations` leaves, the phase with its own limit of 2
followed the default. When the core service returned its own value, it still
returned 5 after the default of `uvm_phase` was set to 8.

Verilator 5.054 printed the same lines as kirimasim for the official release
and the fix-mode build.

The full-suite results for 0001 to 0051 are in
[PHASE-WAIT](phase-wait.md#full-suite).

## Limits

- In the fix mode a phase follows later changes of the default until it is
  given its own limit. In the official release a phase keeps the default of
  the time it was created.
- A core service that replaces the default one keeps its own
  `set_phase_max_ready_to_end` and `get_phase_max_ready_to_end`.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "i48$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-9]-*.patch patches/004[0-8]-*.patch
done
for lib in 2020.3.2 2020.3.2-i48compat 2020.3.2-i48fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=phase_ready_limit_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/phase_ready_limit_controls.sv | grep '^UT:'
done
```

The full-suite commands for 0001 to 0051 are in
[PHASE-WAIT](phase-wait.md#reproduction).
