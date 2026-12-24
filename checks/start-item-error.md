# M3 SEQ START-ITEM-ERROR — the severity of the argument checks of start_item

[日本語](start-item-error.ja.md) · [Patch 0056](../patches/0056-start-item-argument-errors.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 14.2.6.2 says that `start_item` generates an error message
and returns immediately when the item is null, when it is a sequence, and
when no sequencer can be found for it. UVM 2020.3.2 reports these three cases
as fatal (group L018).

In the fix mode, [0056](../patches/0056-start-item-argument-errors.patch)
reports them with `UVM_ERROR` and returns, as before. The ids and texts of the
messages are unchanged. Without the macro the official code is compiled and
each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The three tests of the group fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_START_ITEM_ERROR`.

[`seq_item_controls.sv`](seq_item_controls.sv) catches every error and fatal
message and records its severity and id. Without a plusarg, a sequence calls
`start_item` with a null item and with a sequence; with `+LONE`, a sequence
without a sequencer calls `start_item` with an item. The official release and
the compatible-mode build printed the same lines:

| Call | Official release | Fix mode |
|---|---|---|
| `start_item` with a null item | fatal `NULLITM` | error `NULLITM` |
| `start_item` with a sequence | fatal `SEQNOTITM` | error `SEQNOTITM` |
| `start_item` without a sequencer | fatal `SEQ`, then a null handle in `finish_item` | error `SEQ`; see [FINISH-ITEM-CHECK](finish-item-check.md) |

The change is the report function on three lines, and the compatible-mode
build compiles the official one, so it serves as the reverted change.
Verilator 5.054 printed the same lines as kirimasim for the official release
and the fix-mode build in all four cases, and stopped the official release at
the same null handles.

The full-suite results for 0001 to 0058 are in
[FINISH-ITEM-CALLS](finish-item-calls.md#full-suite).

## Limits

- A test that relied on these fatal messages to stop the simulation now goes
  on after the error.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "q58$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-9]-*.patch patches/004[0-9]-*.patch patches/005[0-8]-*.patch
done
for arg in +NONE +FINISH_NULL +FINISH_SEQ +LONE; do
  for lib in 2020.3.2 2020.3.2-q58compat 2020.3.2-q58fix; do
    src="$SUITE/third_party/uvm/$lib/src"
    "$KIRIMASIM" --timescale=1ns/1ps --top=seq_item_controls "+incdir+$src" -DUVM_NO_DPI \
      "$src/uvm_pkg.sv" checks/seq_item_controls.sv "$arg" | grep '^UT:'
  done
done
```

The same commands serve [FINISH-ITEM-CHECK](finish-item-check.md) and
[FINISH-ITEM-CALLS](finish-item-calls.md). `+NONE` selects no case. The
full-suite commands for 0001 to 0058 are in
[FINISH-ITEM-CALLS](finish-item-calls.md#reproduction).
