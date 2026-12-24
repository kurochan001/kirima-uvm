# M3 SEQ FINISH-ITEM-CHECK — the argument checks of finish_item

[日本語](finish-item-check.ja.md) · [Patch 0057](../patches/0057-finish-item-argument-checks.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 14.2.6.3 says that `finish_item` generates an error message
and returns immediately when the item is null, when it is a sequence, and
when the sequencer of the item is null. UVM 2020.3.2 does not check the item,
so a null item stops the simulation at a null handle. It reports a missing
sequencer as fatal and then calls `mid_do` and the null sequencer, which
also stops at a null handle (group L016).

In the fix mode, [0057](../patches/0057-finish-item-argument-checks.patch)
makes `finish_item` first report a null item and a sequence with
`UVM_ERROR`, with the ids that `start_item` uses, and return. It reports a
missing sequencer with `UVM_ERROR`, with the official id and text, and
returns before `mid_do`. Items that pass the checks are unchanged. Without
the macro the official code is compiled and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The three tests of the group fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_FINISH_ITEM_CHECK`.

[`seq_item_controls.sv`](seq_item_controls.sv), described in
[START-ITEM-ERROR](start-item-error.md), runs each case that stops the
official release on its own. The official release and the compatible-mode
build printed the same lines:

| Case | Official release | Fix mode |
|---|---|---|
| `+FINISH_NULL`: `finish_item` with a null item | stops at a null handle in `finish_item` | error `NULLITM`, no `mid_do` |
| `+FINISH_SEQ`: `finish_item` with a sequence | stops at a null handle in `finish_item` | error `SEQNOTITM`, no `mid_do` |
| `+LONE`: `finish_item` with an item without a sequencer | fatal `STRITM`, then stops at a null handle | error `STRITM`, no `mid_do` |

The compatible-mode build serves as the reverted change. Three mutations of
the fix mode were caught: without the null check, `finish_item` with a null
item stopped at a null handle again; without the check for a sequence, the
sequence was reported as `STRITM`; and without the return after `STRITM`,
the item went on to a null handle.
Verilator 5.054 printed the same lines as kirimasim for the official release
and the fix-mode build in all four cases, and stopped the official release at
the same null handles.

The full-suite results for 0001 to 0058 are in
[FINISH-ITEM-CALLS](finish-item-calls.md#full-suite).

## Limits

- The two new messages reuse the ids `NULLITM` and `SEQNOTITM` of
  `start_item`, so report filters for those ids also apply to
  `finish_item`.

## Reproduction

The commands are in [START-ITEM-ERROR](start-item-error.md#reproduction).
The full-suite commands for 0001 to 0058 are in
[FINISH-ITEM-CALLS](finish-item-calls.md#reproduction).
