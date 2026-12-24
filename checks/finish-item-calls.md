# M3 SEQ FINISH-ITEM-CALLS — the sequence methods that finish_item calls

[日本語](finish-item-calls.ja.md) · [Patch 0058](../patches/0058-finish-item-sequence-calls.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 14.2.6.3 says that `finish_item` calls `mid_do`, then
`send_request` of this sequence with `rerandomize` 0, then
`wait_for_item_done` of this sequence with the transaction id of the item,
and then `post_do`. UVM 2020.3.2 calls `send_request` and
`wait_for_item_done` of the sequencer directly, with -1 as the transaction
id. Overrides of the two sequence methods are never called, and the wait
accepts the completion of any item of the sequence (group L012).

In the fix mode, [0058](../patches/0058-finish-item-sequence-calls.patch)
makes `finish_item` call `send_request(item, 0)` and
`wait_for_item_done(item.get_transaction_id())` of the sequence when the
sequencer of the item is the sequencer of the sequence. Those methods reach
the same sequencer. The sequencer gives the item its transaction id when it
receives it, so the wait is for that item. An item sent to another sequencer
still goes there directly, as in the official release, because the two
sequence methods always use the sequencer of the sequence. Without the macro
the official code is compiled and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The four tests of the group fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_FINISH_ITEM_CALLS`.

Without a plusarg, [`seq_item_controls.sv`](seq_item_controls.sv), described
in [START-ITEM-ERROR](start-item-error.md), sends two items with values 10
and 11 to the sequencer of the sequence and one with value 20 to a second
sequencer. The overrides of the sequence count the calls and record the
transaction ids. The official release and the compatible-mode build printed
the same lines:

| Observation | Official release | Fix mode |
|---|---|---|
| `mid_do` calls | 3 | the same |
| `send_request` calls of the sequence, with `rerandomize` 1 | 0, no | 2, no |
| `wait_for_item_done` calls of the sequence and their ids | none | 2: 1 and 2 |
| Values received by the two drivers | 10 and 11; 20 | the same |

The compatible-mode build serves as the reverted change. Three mutations of
the fix mode were caught: with `send_request` of the sequencer always used,
the sequence counted no calls; with -1 passed to the wait, the ids were -1;
and with `send_request` of the sequence used for the second sequencer too,
the item for it went to the first sequencer and the run did not finish.
Verilator 5.054 printed the same lines as kirimasim for the official release
and the fix-mode build in all four cases, and stopped the official release at
the same null handles.

### Full suite

On the full suite, with four workers, the default seed, `UVM_NO_DPI` and 900
seconds per test, the compatible-mode build of 0001 to 0058 gave the same
verdicts and reasons as the official release on all 2,829 tests, and the same
whole output on all 2,517 tests that print output. Compared with the
fix-mode build of 0001 to 0051 from [PHASE-WAIT](phase-wait.md#full-suite),
the fix-mode build of 0001 to 0058 changed 15 tests and nothing else, and all
15 now match: the one of [OBJECTION-TOTALS](objection-totals.md), the two of
[TR-BEGIN-RECORD](tr-begin-record.md), the one of
[TLM2-PT-BW](tlm2-pt-bw.md), the one of
[PHASE-RTE-THREADS](phase-rte-threads.md), the three of
[START-ITEM-ERROR](start-item-error.md), the three of
[FINISH-ITEM-CHECK](finish-item-check.md) and the four of FINISH-ITEM-CALLS.
The build had 2,493 matches, 188 failures and 148 unsupported.

## Limits

- An item of a type that the sequencer accepts but the request type of the
  sequence does not is now reported as fatal by `send_request` of the
  sequence.
- A driver that changes the transaction id of a request before it calls
  `item_done` no longer ends the wait for that request.

## Reproduction

The commands for the controls are in
[START-ITEM-ERROR](start-item-error.md#reproduction).

The builds come from the commands in
[START-ITEM-ERROR](start-item-error.md#reproduction). For the full suite,
`$SUITE/out/a.json` and `$SUITE/out/cap-a` are the official run and capture
from the [setup](../docs/failures.md#reproduction) and
[the C0 checks](compat.md#reproduction), and `$SUITE/out/l51fix.json` the
fix-mode run of 0001 to 0051 from [PHASE-WAIT](phase-wait.md#reproduction).
The runners exit 1 because failures remain. The comparisons should exit 0.

```sh
cd "$SUITE"
for mode in compat fix; do
  python3 tools/run_with_uvm.py --lock "out/2020.3.2-q58$mode.lock" \
    tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json "out/q58$mode.json"
done
cd "$KIRIMA_UVM"
python3 tools/full_output_uvm.py capture "$SUITE" --lock "$SUITE/out/2020.3.2-q58compat.lock" -- \
  --simulator kirimasim --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-q58compat" -j 4
python3 tools/full_output_uvm.py compare --expect-count 2729 "$SUITE/out/cap-a" "$SUITE/out/cap-q58compat"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/a.json" "$SUITE/out/q58compat.json"
expect=()
for id in $(awk -F, '($1 == "CORE" && $2 ~ /^L(031|082|085|090)$/) ||
    ($1 == "SEQ" && $2 ~ /^L(012|016|018)$/) {print $3}' docs/failures.csv); do
  expect+=(--expect-fix "$id")
done
python3 tools/compare_runs.py --expect-count 2829 "${expect[@]}" \
  "$SUITE/out/l51fix.json" "$SUITE/out/q58fix.json"
```
