# M3 RECORD CB-DELETE — deleting a callback from an object without callbacks

[日本語](cb-delete.ja.md) · [Patch 0021](../patches/0021-callback-delete-null-queue.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 10.7.2.3.3 says that `uvm_callbacks::delete` issues a
warning when the callback is not in the queue of the object, and B.4.1 that
using a callback type with an object type it is not registered with issues a
warning. UVM 2020.3.2 looks the object up in its pool and searches the queue
it gets. When no callback was ever added to the object, that queue is null,
and the search stops the simulation with a null handle access (group L143).

In the fix mode, [0021](../patches/0021-callback-delete-null-queue.patch)
treats a null queue as one without the callback, so the method issues its
`CBUNREG` warning that the callback is not registered to the object. Other
calls are unchanged. Without the macro the official code is compiled and
each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The test of the group stops with a null handle access with the official
release and the compatible-mode build, and matched its expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_CB_DELETE`. The other 69 suite tests
that use callbacks gave the same results with the builds of 0001 to 0021 in
both modes.

[`cb_delete_controls.sv`](cb_delete_controls.sv) deletes a callback from an
object that never had callbacks, then adds a callback to another object,
deletes it and deletes it again, and prints the number of callbacks and the
warnings. Built with `-DCB_DELETE_OFFICIAL` it first adds another callback
to the first object, so that the object has a queue. The official release
and the compatible-mode build with the define, and the fix-mode build both
ways, printed the same lines:

| Step | Result |
|---|---|
| Delete from the object without callbacks | Warning `CBUNREG`: `Callback a cannot be removed from object fresh because it is not currently registered to that object.` |
| Add to the other object | 1 callback |
| Delete it | 0 callbacks |
| Delete it again | The same warning for object `used` |

The official release without the define stops at the first step with a null
handle access. A mutation that kept the official search in the fix mode
stopped in the same way.

Verilator 5.054 printed the same lines as kirimasim for the official release
with the define and for the fix-mode build without it, and stopped the
official release without the define with a null pointer error.

The full-suite results for 0001 to 0025 are in
[PACK-SIZE](pack-size.md#full-suite).

## Limits

- `delete` still does not check that the callback type is registered with
  the object type, as `add` does. An unregistered pair gets the warning only
  when the callback is not in the queue, which is the case for a pair that
  `add` refused.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "d21$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[01]-*.patch
done
for run in 2020.3.2:-DCB_DELETE_OFFICIAL 2020.3.2-d21compat:-DCB_DELETE_OFFICIAL \
    2020.3.2-d21fix:-DCB_DELETE_OFFICIAL 2020.3.2-d21fix:-DNONE; do
  src="$SUITE/third_party/uvm/${run%%:*}/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=cb_delete_controls "+incdir+$src" -DUVM_NO_DPI \
    "${run#*:}" "$src/uvm_pkg.sv" checks/cb_delete_controls.sv | grep '^UT:'
done
```

The full-suite commands for 0001 to 0025 are in
[PACK-SIZE](pack-size.md#reproduction).
