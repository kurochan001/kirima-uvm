# M3 CORE PHASE-RTE-THREADS — threads spawned in phase_ready_to_end

[日本語](phase-rte-threads.ja.md) · [Patch 0055](../patches/0055-phase-ready-to-end-threads.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 13.1.4.3 says that threads spawned in the `phase_started`,
`phase_ready_to_end` and `phase_ended` callbacks are not affected when the
phase ends. UVM 2020.3.2 calls `phase_ready_to_end` of a task phase from
inside the fork that waits for the end of the phase, and ends that fork with
`disable fork`, which also kills every thread the callbacks spawned
(group L090).

In the fix mode, [0055](../patches/0055-phase-ready-to-end-threads.patch)
starts a helper process next to that fork. The fork asks the helper to call
`phase_ready_to_end` and waits until the call returns, so the threads spawned
in the callbacks belong to the helper and keep running. The helper stops
after the fork ends. The callbacks still run in the same time step, and
threads spawned in the task of the phase still end with the phase. Without
the macro the official code is compiled and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The test of the group fails with the official release and the
compatible-mode build, and matched its expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_PHASE_RTE_THREADS`. The other 224
suite tests that use `phase_ready_to_end`, phase jumps or the phase hopper
gave the same results with the compatible-mode build of 0001 to 0055 as with
the official release, and with the fix-mode build as with that of 0001 to
0051.

In [`phase_rte_threads_controls.sv`](phase_rte_threads_controls.sv) the
callbacks of the task phase `pre_reset` each spawn a thread that waits 4 ns.
`phase_ready_to_end` raises an objection on its first call and drops it 2 ns
later, so it is called twice. The task of the phase also spawns a thread,
which waits 10 ns. The official release and the compatible-mode build
printed the same lines:

| Thread | Official release | Fix mode |
|---|---|---|
| From `phase_started` | finished at 4 | the same |
| From the first `phase_ready_to_end`, called at 1 | never finished | finished at 5 |
| From the second `phase_ready_to_end`, called at 3 | never finished | finished at 7 |
| From `phase_ended` | finished at 7 | the same |
| From the task of the phase | never finished | the same |

The function phase `end_of_elaboration` called no `phase_ready_to_end` in
either build.

The compatible-mode build serves as the reverted change. Two mutations of
the fix mode were tried. With the call made in the fork again, the threads of
`phase_ready_to_end` never finished, and the mutation was caught. With the
fork no longer waiting for the helper, the lines did not change, because the
fork waits for the NBA region right after the call and the helper runs
before it; this check cannot tell the two apart.
Verilator 5.054 printed the same lines as kirimasim for the official release
and the fix-mode build.

The full-suite results for 0001 to 0058 are in
[FINISH-ITEM-CALLS](finish-item-calls.md#full-suite).

## Limits

- `phase_ready_to_end` of task phases now runs in the helper process, not in
  the process that waits for the end of the phase. Code that compares
  `process::self()` with another process in the callback sees a different
  process.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "p55$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-9]-*.patch patches/004[0-9]-*.patch patches/005[0-5]-*.patch
done
for lib in 2020.3.2 2020.3.2-p55compat 2020.3.2-p55fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=phase_rte_threads_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/phase_rte_threads_controls.sv | grep '^UT:'
done
```

The full-suite commands for 0001 to 0058 are in
[FINISH-ITEM-CALLS](finish-item-calls.md#reproduction).
