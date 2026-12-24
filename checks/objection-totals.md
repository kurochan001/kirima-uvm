# M3 CORE OBJECTION-TOTALS — totals of intermediate objects in propagation mode 0

[日本語](objection-totals.ja.md) · [Patch 0052](../patches/0052-objection-skipped-totals.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 10.5.1.3.2 says that with propagation mode 0 all the
intermediate callbacks between the source and the top are skipped, and
10.5.1.5.4 says that `get_objection_total` returns the number of objections
raised by an object and all its descendants. In mode 0, UVM 2020.3.2 passes
each raise and drop of the source straight to the top, so the objects between
them keep a total of 0 (group L082).

In the fix mode, [0052](../patches/0052-objection-skipped-totals.patch) makes
each such raise or drop also change the totals of the objects between the
source and the top, without calling their hooks. `get_objection_total` and
`wait_for_total_count` of those objects then count the objections of their
descendants, as in mode 1. Mode 1 is unchanged. Without the macro the
official code is compiled and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The test of the group fails with the official release and the
compatible-mode build, and matched its expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_OBJECTION_TOTALS`. The other 364
suite tests that use objections gave the same results with the builds of 0001
to 0052 in both modes, apart from the five tests that 0048, 0049 and 0051
change.

[`objection_totals_controls.sv`](objection_totals_controls.sv) builds the
hierarchy test, a, b and c, and makes two objections, one in mode 0 and one in
mode 1. It raises two objections on c, then one on b, then drops those of c
and of b, and prints the totals of c, b, a, the test and the root after each
step. It then raises the same objections again, drops that of b first and
then those of c. The official release and the compatible-mode build printed
the same lines:

| Step | Mode 0, official release | Mode 0, fix mode | Mode 1, both |
|---|---|---|---|
| Two raised on c | 2/0/0/0/2 | 2/2/2/2/2 | 2/2/2/2/2 |
| One raised on b | 2/1/0/0/3 | 2/3/3/3/3 | 2/3/3/3/3 |
| The two of c dropped | 0/1/0/0/1 | 0/1/1/1/1 | 0/1/1/1/1 |
| The one of b dropped | 0/0/0/0/0 | the same | the same |
| Raised again, the one of b dropped first | 2/0/0/0/2 | 2/2/2/2/2 | 2/2/2/2/2 |
| Then the two of c dropped | 0/0/0/0/0 | the same | the same |

In both builds a, which is never a source, received no hooks in mode 0 and
four in mode 1. A waiter for a total of 3 on a in mode 0 never returned with
the official release, and returned after the raise on b in the fix mode.
When b dropped its objection before c, `all_dropped` ran once for b in
mode 1 in both builds. In mode 0 it ran once with the official release, when
b dropped its own objection, and not at all in the fix mode.

The compatible-mode build serves as the reverted change. Three mutations of
the fix mode were caught: without the new totals the official lines came
back; with drops ignored the totals of b, a and the test stayed up; and with
only the parent of the source changed, a and the test kept wrong totals.
Verilator 5.054 printed the same lines as kirimasim for the official release
and the fix-mode build.

The full-suite results for 0001 to 0058 are in
[FINISH-ITEM-CALLS](finish-item-calls.md#full-suite).

## Limits

- In mode 0 an object that drops all its own objections while its
  descendants still hold some no longer reaches a total of 0 then, so it gets
  no drain and no `all_dropped` for that drop. Its total reaches 0 when the
  drops of the descendants pass it, and those are intermediate callbacks,
  which mode 0 skips. Code that waits for `all_dropped` of such an object in
  mode 0 no longer sees it.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "m52$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-9]-*.patch patches/004[0-9]-*.patch patches/005[0-2]-*.patch
done
for lib in 2020.3.2 2020.3.2-m52compat 2020.3.2-m52fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=objection_totals_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/objection_totals_controls.sv | grep '^UT:'
done
```

The full-suite commands for 0001 to 0058 are in
[FINISH-ITEM-CALLS](finish-item-calls.md#reproduction).
