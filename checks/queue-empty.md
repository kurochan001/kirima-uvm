# M3 CORE QUEUE-EMPTY — popping an empty uvm_queue

[日本語](queue-empty.ja.md) · [Patch 0029](../patches/0029-queue-pop-empty-warning.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 11.3.2.8 and 11.3.2.9 say that `pop_front` and `pop_back`
of an empty `uvm_queue` shall issue a warning and return the value of a
nonexistent array entry of type `T`, as IEEE 1800 Table 7-1 defines it. UVM
2020.3.2 pops the SystemVerilog queue without a check. UVM reports nothing,
and any message comes from the simulator, outside the report handlers and
catchers (groups L036 and L083, three tests).

In the fix mode, [0029](../patches/0029-queue-pop-empty-warning.patch) makes
both methods report `QUEUEPOP` as a warning when the queue is empty, like
the `QUEUEGET` warning of `get`, and return an unassigned variable of type
`T`, which holds that value. Without the macro the official code is compiled
and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The three tests of the groups fail with the official release and the
compatible-mode build, where no warning reaches the catcher, and matched
their expected output with `KIRIMA_UVM_FIX_ALL` or
`KIRIMA_UVM_FIX_QUEUE_EMPTY`. The other 11 suite tests that use `uvm_queue`
gave the same results with the builds of 0001 to 0029 in both modes.

[`queue_empty_controls.sv`](queue_empty_controls.sv) pops empty queues of
four-state, two-state, string, enum and class types, a queue that was
filled and emptied again, and finally a queue with two entries. A catcher
counts the `QUEUEPOP` warnings. The official release cannot emulate the
fix, so the controls have no define. The official release and the
compatible-mode build printed the same lines, with no warning counted.
kirimasim printed its own warning once at each of the two pops in
`uvm_queue.svh`, which the catcher does not see. The fix-mode build returned the same values and
counted one warning for each of the seven empty pops, with a line naming
the method. It counted none for the pops of entries.

Each of two mutations changed the output: leaving out the warning gave the
official counts, and warning when one entry was left returned the default
value instead of that entry.

Verilator 5.054 counted the same warnings as kirimasim for the official
release and the fix-mode build. As a two-state simulator, it returned 0
instead of x for the empty four-state and enum queues in both builds.

The full-suite results for 0001 to 0033 are in
[HEARTBEAT](heartbeat.md#full-suite).

## Limits

- Code that pops a `uvm_queue` until the pop returns the default value gets
  one warning for the last pop in the fix mode. Checking `size()` first
  avoids it.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "n29$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch
done
for lib in 2020.3.2 2020.3.2-n29compat 2020.3.2-n29fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=queue_empty_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/queue_empty_controls.sv | grep '^UT:'
done
```

The full-suite commands for 0001 to 0033 are in
[HEARTBEAT](heartbeat.md#reproduction).
