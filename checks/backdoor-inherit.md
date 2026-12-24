# M3 RAL BACKDOOR-INHERIT — an inherited backdoor that is not stored

[日本語](backdoor-inherit.ja.md) · [Patch 0084](../patches/0084-backdoor-inherit.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 18.4.6.1 and 18.6.7.1 say that `get_backdoor` of a register or
a memory returns its user-defined backdoor and, when `inherited` is true, that
of the parent block if it has none. UVM 2020.3.2 stores the backdoor that it
finds in a block as if it had been set for the register or the memory, so
`get_backdoor(0)` returns it later, and a later change in the blocks is not seen
(group L120).

In the fix mode, [0084](../patches/0084-backdoor-inherit.patch) makes both
methods return the inherited backdoor without storing it, as
`uvm_reg_block::get_backdoor` does. Without the macro the official code is
compiled and each line keeps its number.

## Results on 25 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The test of the group fails with the official release and the compatible-mode
build, and matched its expected output with `KIRIMA_UVM_FIX_ALL` or
`KIRIMA_UVM_FIX_BACKDOOR_INHERIT`.

[`ral_backdoor_controls.sv`](ral_backdoor_controls.sv) prints the names of the
backdoors that a register and a memory in a child block return. The register and
the memory gave the same names in each build. The official release and the
compatible-mode build printed the same lines:

| Step | Official release: inherited, own | Fix mode: inherited, own |
|---|---|---|
| The parent block has `outer` | `outer`, `outer` | `outer`, none |
| The child block then sets `inner` | `outer`, `outer` | `inner`, none |
| The register and the memory set `own` | `own`, `own` | `own`, `own` |

The compatible-mode build serves as the reverted change. A mutation that returns
no inherited backdoor changed two lines. Verilator 5.054 printed the same lines
as kirimasim for the official release and the fix-mode build.

The full-suite results for 0001 to 0088 are in
[PREDICTOR-TARGET](predictor-target.md#full-suite).

## Limits

- `set_backdoor` of a register warns when the previous backdoor still has update
  threads. In the fix mode it no longer finds an inherited backdoor there.

## Reproduction

Prepare the builds as in [PREDICTOR-TARGET](predictor-target.md#reproduction).
The commands for `ral_backdoor_controls.sv` are there too.
