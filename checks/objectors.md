# M3 CORE OBJECTORS — the list of objectors after a drop

[日本語](objectors.ja.md) · [Patch 0032](../patches/0032-objection-objectors-held.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 10.5.1.5.1 says that `uvm_objection::get_objectors` returns
the objects that raised an objection but have not dropped it. UVM 2020.3.2
lists every object with an entry in the table of source counts. A drop to
zero leaves the entry at 0 until the background process that waits for the
drain time and the `all_dropped` callbacks removes it. Until then, an object
that dropped all its objections is still listed (group L081).

In the fix mode, [0032](../patches/0032-objection-objectors-held.patch)
lists only the objects whose source count is above 0. Once the background
process has removed an entry, the result is the same as before. The library
uses the list only for a trace when a phase times out. Without the macro
the official code is compiled and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The test of the group fails with the official release and the
compatible-mode build, where the dropped object is still listed, and
matched its expected output with `KIRIMA_UVM_FIX_ALL` or
`KIRIMA_UVM_FIX_OBJECTORS`. The other 785 suite tests that mention
objections gave the same results with the builds of 0001 to 0032 in both
modes.

[`objectors_controls.sv`](objectors_controls.sv) raises objections for
three objects, two for `b`, drops them one by one, raises `a` again, and
prints the sorted names that `get_objectors` lists. The controls do not call
`run_test`, so the background process does not run. The official release
cannot emulate the fix, so the controls have no define. The official release
and the compatible-mode build printed the same lines. The fix-mode build
differed after the first drop:

| After | Official release | Fix mode |
|---|---|---|
| Raising `a`, `b` twice and `c` | `a b c` | `a b c` |
| Dropping `a` | `a b c` | `b c` |
| Dropping `b` once | `a b c` | `b c` |
| Dropping `b` again | `a b c` | `c` |
| Raising `a` again | `a b c` | `a c` |

The total counts were the same in all builds. A mutation that listed only
counts above 1 left out `a` and `c` from the start.

Verilator 5.054 printed the same lines as kirimasim for the official release
and the fix-mode build.

The full-suite results for 0001 to 0033 are in
[HEARTBEAT](heartbeat.md#full-suite).

## Limits

- Code that reads `get_objectors` right after a drop and expects the
  dropped object until the drain finishes sees it left out in the fix mode.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "q32$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-2]-*.patch
done
for lib in 2020.3.2 2020.3.2-q32compat 2020.3.2-q32fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=objectors_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/objectors_controls.sv | grep '^UT:'
done
```

The full-suite commands for 0001 to 0033 are in
[HEARTBEAT](heartbeat.md#reproduction).
