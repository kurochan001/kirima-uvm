# M3 CORE CB-NEXT — the callback iterator after the last callback

[日本語](cb-next.ja.md) · [Patch 0046](../patches/0046-callback-next-exhausted.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 10.7.2.4.3 says that once `uvm_callbacks::get_next` finds no
more callbacks, it keeps returning null until `get_first` resets the
iterator. UVM 2020.3.2 leaves the iterator after the last callback and moves
it on by one with each further call. If callbacks are added after that, a
later `get_next` returns one of them and skips the ones before it (group
L035).

In the fix mode, [0046](../patches/0046-callback-next-exhausted.patch) makes
`get_next` set the iterator to the largest `int` when it finds no more
callbacks, and leave an iterator with that value where it is. `get_prev`
starts such an iterator from the last callback, rather than counting down
from the largest `int`, as the official `get_prev` does after one `get_next`
past the end. Without the macro the official code is compiled and each
line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The two tests of the group fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_CB_NEXT`. The other 848 suite tests
that use callbacks gave the same results with the builds of 0001 to 0046 in
both modes, apart from five tests that 0039 and 0044 fix.

[`cb_next_controls.sv`](cb_next_controls.sv) gives each case its own object.
It runs `get_next` past the last callback, adds callbacks and calls `get_next`
again, for an object, an empty queue, `uvm_callback_iter` and the typewide
queue. It then calls `get_prev` after `get_next` has run past the end. The
official release and the compatible-mode build printed the same lines:

| Case | Official release | Fix mode |
|---|---|---|
| `a`, `b`, past the end, add `c`, `d`, `e`, three `get_next` calls | `d`, `e`, null | null, null, null |
| Two `get_next` calls on an empty queue, add `e1` to `e4`, two calls | `e4`, null | null, null |
| `uvm_callback_iter` past the end, add two, two `next` calls | `i3`, null | null, null |
| Typewide `t1` past the end, add `t2`, `t3`, one call | `t3` | null |
| `get_first` after each of these | the first callback | the same |
| `get_prev` four times after running past `p1`, `p2` | `p2`, `p1`, null, null | the same |
| `get_prev` twice after running past `q1`, `q2` and adding `q3` | `q2`, `q1` | `q3`, `q2` |
| `get_prev` twice after running past `r1` to `r3` and deleting `r3` | `r2`, `r1` | the same |
| `QUEUEGET` warnings | 1 | 0 |
| Callbacks of the six objects counted by a `get_first` loop | 5, 4, 3, 2, 3, 2 | the same |

The official warning comes from the last case: `get_prev` reads the deleted
position first.

We also made two changes to the fix-mode macros. Leaving the iterator after
the last callback gave the official lines again. Starting `get_prev` one
position after the last callback gave three `QUEUEGET` warnings.

Verilator 5.054 printed the same lines as kirimasim for the fix-mode build.
With the official release it printed the first seven lines and stopped in the
case with the deleted callback, at a null pointer dereference in `get_prev`
(line 1094 of `uvm_callback.svh`). There `uvm_queue::get` returns null for
the deleted position, the `$cast` of that null succeeds on Verilator, and
`get_prev` calls `callback_mode` on the null handle. On kirimasim the `$cast`
fails and `get_prev` goes on. The fix-mode `get_prev` does not read that
position.

### Full suite

On the full suite, with four workers, the default seed, `UVM_NO_DPI` and 900
seconds per test, the compatible-mode build of 0001 to 0046 gave the same
verdicts and reasons as the official release on all 2,829 tests, and the same
whole output on all 2,517 tests that print output. Compared with the
fix-mode build of 0001 to 0038 from [STREAM-WARN](stream-warn.md#full-suite),
the fix-mode build of 0001 to 0046 changed 16 tests and nothing else, and all
16 now match: the four of [PORT-BASE](port-base.md), the two of
[POOL-LOOKUP](pool-lookup.md), the one of [FREE-STREAM](free-stream.md), the
two of [FIFO-PEEK](fifo-peek.md), the two of
[POOL-PRECEDENCE](pool-precedence.md), the two of [REAL-RADIX](real-radix.md),
the one of [DOMAINS-LIST](domains-list.md) and the two of CB-NEXT. The build
had 2,473 matches, 208 failures and 148 unsupported.

## Limits

- After `get_next` has run past the end, the fix-mode `get_prev` starts from
  the callback that is last at that time. The official `get_prev` starts one
  position before the iterator, which each `get_next` past the end moves on
  by one. It can therefore read positions past the end, with a `QUEUEGET`
  warning for each, or start from an earlier last callback when callbacks
  were added.
- An iterator that a caller sets to the largest `int` is treated as one that
  `get_next` has run past the end.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "f46$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-9]-*.patch patches/004[0-6]-*.patch
done
for lib in 2020.3.2 2020.3.2-f46compat 2020.3.2-f46fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=cb_next_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/cb_next_controls.sv | grep '^UT:'
done
```

For the full suite, `$SUITE/out/a.json` and `$SUITE/out/cap-a` are the
official run and capture from the [setup](../docs/failures.md#reproduction) and
[the C0 checks](compat.md#reproduction), and `$SUITE/out/w38fix.json` the
fix-mode run of 0001 to 0038 from [STREAM-WARN](stream-warn.md#reproduction).
The runners exit 1 because failures remain. The comparisons should exit 0.

```sh
cd "$SUITE"
for mode in compat fix; do
  python3 tools/run_with_uvm.py --lock "out/2020.3.2-f46$mode.lock" \
    tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json "out/f46$mode.json"
done
cd "$KIRIMA_UVM"
python3 tools/full_output_uvm.py capture "$SUITE" --lock "$SUITE/out/2020.3.2-f46compat.lock" -- \
  --simulator kirimasim --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-f46compat" -j 4
python3 tools/full_output_uvm.py compare --expect-count 2729 "$SUITE/out/cap-a" "$SUITE/out/cap-f46compat"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/a.json" "$SUITE/out/f46compat.json"
expect=()
for id in $(awk -F, '$1 == "CORE" && $2 ~ /^L(027|035|037|062|065|071|076|084|089|149|150)$/ {print $3}' docs/failures.csv); do
  expect+=(--expect-fix "$id")
done
python3 tools/compare_runs.py --expect-count 2829 "${expect[@]}" \
  "$SUITE/out/w38fix.json" "$SUITE/out/f46fix.json"
```
