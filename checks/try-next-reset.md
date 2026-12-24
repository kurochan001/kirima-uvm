# M3 SEQ TRY-NEXT-RESET — try_next_item after the selected sequence ends

[日本語](try-next-reset.ja.md) · [Patch 0067](../patches/0067-try-next-item-reset.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 15.5.2.4 says that `try_next_item` returns null when no
item is available, and `item_done` applies to a returned item. When the
sequence that won the arbitration of `try_next_item` is killed or finishes
before it sends its item, UVM 2020.3.2 arbitrates again and, if no other
sequence is waiting, returns null with the flags of a pending item still
set. The next `get_next_item` or `try_next_item` then reports that it was
called twice without `item_done` and returns no item (group L094).

In the fix mode, [0067](../patches/0067-try-next-item-reset.patch) makes
`try_next_item` clear the two flags when that second arbitration finds no
sequence, so the next call arbitrates normally. Without the macro the
official code is compiled and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The test of the group fails with the official release and the
compatible-mode build, and matched its expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_TRY_NEXT_RESET`.

In [`sequencer_flow_controls.sv`](sequencer_flow_controls.sv), described in
[PUSH-SQR-DONE](push-sqr-done.md), a sequence wins the arbitration of
`try_next_item` and is killed before it sends its item. Another sequence then
sends the value 22, and the driver asks for it with `try_next_item` and, in a
second run, with `get_next_item`, waiting at most 5 ns. The official release
and the compatible-mode build printed the same lines:

| Step | Official release | Fix mode |
|---|---|---|
| `try_next_item` after the kill | null | null |
| Then `try_next_item` | null and an error that it was called twice | the item 22 |
| Then `get_next_item` | null and the same error | the item 22 |
| The second sequence finishes | no | yes |

The compatible-mode build serves as the reverted change. Two mutations were
caught: without clearing `sequence_item_requested`, `get_next_item` waited
for an item that never came; and without clearing `get_next_item_called`,
both calls reported the error again. Verilator 5.054 printed the same lines
as kirimasim for the official release and the fix-mode build.

### Full suite

On the full suite, with four workers, the default seed, `UVM_NO_DPI` and 900
seconds per test, the compatible-mode build of 0001 to 0067 gave the same
verdicts and reasons as the official release on all 2,829 tests, and the same
whole output on all 2,517 tests that print output. Compared with the
fix-mode build of 0001 to 0058 from
[FINISH-ITEM-CALLS](finish-item-calls.md#full-suite), the fix-mode build of
0001 to 0067 changed 16 tests and nothing else. Fourteen now match: the three
of [KILL-POST-HOOKS](kill-post-hooks.md), the two of
[RESPONSE-REPORT-DEFAULT](response-report-default.md), the two of
[STOP-SEQ-OBJECTION](stop-seq-objection.md), the three of
[PUSH-SQR-DONE](push-sqr-done.md), and the one each of
[ARB-USER-ONE](arb-user-one.md), [SEQ-DEPTH](seq-depth.md),
[ITEM-REPORT-FILTER](item-report-filter.md) and TRY-NEXT-RESET. The two of
[RESPONSE-DEPTH-CHECK](response-depth-check.md) print their expected lines,
but fail because the suite does not declare the error they expect. The build
had 2,507 matches, 174 failures and 148 unsupported. The run used a build in
which one comment line of the file of 0066 had its earlier wording; a
rebuild from these patches differs from it only in that line.

## Limits

- Only the arbitration of `try_next_item` is changed. `get_next_item` does
  not take this path.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root. These builds serve the
pages from [RESPONSE-REPORT-DEFAULT](response-report-default.md) to
TRY-NEXT-RESET.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "v67$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-9]-*.patch patches/004[0-9]-*.patch patches/005[0-9]-*.patch \
    patches/006[0-7]-*.patch
done
for top in sequencer_flow_controls seq_item_state_controls; do
  for lib in 2020.3.2 2020.3.2-v67compat 2020.3.2-v67fix; do
    src="$SUITE/third_party/uvm/$lib/src"
    "$KIRIMASIM" --timescale=1ns/1ps --top="$top" "+incdir+$src" -DUVM_NO_DPI \
      "$src/uvm_pkg.sv" "checks/$top.sv" | grep '^UT:'
  done
done
```

For the full suite, `$SUITE/out/a.json` and `$SUITE/out/cap-a` are the
official run and capture from the [setup](../docs/failures.md#reproduction) and
[the C0 checks](compat.md#reproduction), and `$SUITE/out/q58fix.json` the
fix-mode run of 0001 to 0058 from
[FINISH-ITEM-CALLS](finish-item-calls.md#reproduction).
The runners exit 1 because failures remain. The comparisons should exit 0.

```sh
cd "$SUITE"
for mode in compat fix; do
  python3 tools/run_with_uvm.py --lock "out/2020.3.2-v67$mode.lock" \
    tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json "out/v67$mode.json"
done
cd "$KIRIMA_UVM"
python3 tools/full_output_uvm.py capture "$SUITE" --lock "$SUITE/out/2020.3.2-v67compat.lock" -- \
  --simulator kirimasim --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-v67compat" -j 4
python3 tools/full_output_uvm.py compare --expect-count 2729 "$SUITE/out/cap-a" "$SUITE/out/cap-v67compat"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/a.json" "$SUITE/out/v67compat.json"
expect=()
for id in $(awk -F, '$1 == "SEQ" && $2 ~ /^L(017|019|040|043|091|092|094|095)$/ {print $3}' docs/failures.csv); do
  expect+=(--expect-fix "$id")
done
for id in $(awk -F, '$1 == "SEQ" && $2 == "L041" {print $3}' docs/failures.csv); do
  expect+=(--expect-reason "$id")
done
python3 tools/compare_runs.py --expect-count 2829 "${expect[@]}" \
  "$SUITE/out/q58fix.json" "$SUITE/out/v67fix.json"
```
