# M3 RAL BACKDOOR-READ-PREDICT — the mirror after a backdoor read

[日本語](backdoor-read-predict.ja.md) · [Patch 0085](../patches/0085-backdoor-read-predict.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 18.4.4.10 says that a backdoor read of a register mimics the
effect of reading it through a physical access, for example by setting
clear-on-read bits to 0. After a backdoor read, UVM 2020.3.2 clears and sets
such fields in the design, but predicts the mirror from the value read, so the
mirror no longer matches the design (group L142).

In the fix mode, [0085](../patches/0085-backdoor-read-predict.patch) predicts
the mirror from the value that the read leaves in the design. The read still
returns the value read. Without the macro the official code is compiled and each
line keeps its number.

## Results on 25 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The test of the group fails with the official release and the compatible-mode
build, and matched its expected output with `KIRIMA_UVM_FIX_ALL` or
`KIRIMA_UVM_FIX_BACKDOOR_READ_PREDICT`.

In [`ral_backdoor_controls.sv`](ral_backdoor_controls.sv), described in
[BACKDOOR-INHERIT](backdoor-inherit.md), register `rg` has the 2-bit fields `rc`
(RC), `rs` (RS), `rw` (RW) and `wo` (WO), from the low bits up, and its backdoor
storage holds `99`. The official release and the compatible-mode build printed
the same lines:

| Access | Official release | Fix mode |
|---|---|---|
| Backdoor read | read `19`, stored `9c`, mirror `19` | read `19`, stored `9c`, mirror `1c` |
| Then `peek` | `9c`, mirror `9c` | the same |
| Backdoor read of an 8-bit RW register | read, stored and mirror `a5` | the same |

The compatible-mode build serves as the reverted change. In mutations of the
fix, leaving the predicted value in the item changed the value that the read
returns, and keeping the write-only bits changed the mirror. Verilator 5.054
printed the same lines as kirimasim for the official release and the fix-mode
build.

The full-suite results for 0001 to 0088 are in
[PREDICTOR-TARGET](predictor-target.md#full-suite).

## Limits

- The mirror of write-only fields is still predicted as 0 after a backdoor read,
  as in the official release.
- A check on read still compares the value read with the mirror before the read.

## Reproduction

Prepare the builds as in [PREDICTOR-TARGET](predictor-target.md#reproduction).
The commands for `ral_backdoor_controls.sv` are there too.
