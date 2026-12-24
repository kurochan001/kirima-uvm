# M3 SEQ SEQ-DEPTH — the calculated depth of a sequence item

[日本語](seq-depth.ja.md) · [Patch 0065](../patches/0065-sequence-item-depth.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 14.1.2.9 says that `get_depth` returns the value of the
most recent `set_depth` call or, if `set_depth` has never been called, 1 plus
the number of parents above the item. UVM 2020.3.2 stores the depth that it
calculates in the same variable as `set_depth` and returns that value from
then on, so a later `set_parent_sequence` does not change it (group L092).

In the fix mode, [0065](../patches/0065-sequence-item-depth.patch) makes
`get_depth` return the stored value only after `set_depth` has been called.
Otherwise it calculates the depth from the current parent on each call,
still as the depth of the parent plus 1. Without the macro the official code
is compiled and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The test of the group fails with the official release and the
compatible-mode build, and matched its expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_SEQ_DEPTH`.

[`seq_item_state_controls.sv`](seq_item_state_controls.sv) prints the depth
of a sequence c while its parent changes. The official release and the
compatible-mode build printed the same lines:

| Step | Official release | Fix mode |
|---|---|---|
| Parents b and a above c | 3 | 3 |
| The parent of c becomes a | 3 | 2 |
| c has no parent | 3 | 1 |
| `set_depth(7)`, then the parent b | 7 | 7 |
| An item after `set_item_context` with b, then the parent a | 3 | 3 |

The compatible-mode build serves as the reverted change. A mutation that did
not record the `set_depth` call was caught: the depth after `set_depth(7)`
became 3, and that of the item became 2. Verilator 5.054 printed the same
lines as kirimasim for the official release and the fix-mode build.

The full-suite results for 0001 to 0067 are in
[TRY-NEXT-RESET](try-next-reset.md#full-suite).

## Limits

- `set_item_context`, which `start_item` and `start` call, sets the depth with
  `set_depth`, so a new parent after it does not change the depth, as the
  last row shows.
- A parent whose depth was set with `set_depth` still adds that depth to its
  children, as in the official release, although 14.1.2.9 counts only the
  parents.

## Reproduction

Prepare the builds as in [TRY-NEXT-RESET](try-next-reset.md#reproduction).
The commands for `seq_item_state_controls.sv` are there too.
