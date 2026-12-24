# M3 RAL REG-HOOK-ORDER — register hooks before field hooks

[日本語](reg-hook-order.ja.md) · [Patch 0080](../patches/0080-reg-hook-order.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 18.4.8.1 and 18.4.8.3 say that all register callbacks are
executed before the corresponding field callbacks, and 18.5.6.1 and 18.5.6.3 say
that the field callback methods are invoked after the callback methods on the
containing register. UVM 2020.3.2 calls the `pre_write` and `pre_read` hooks of
the fields first and those of the register after them (groups L049 and L050).

In the fix mode, [0080](../patches/0080-reg-hook-order.patch) makes `uvm_reg`
call its own `pre_write` or `pre_read` method and callbacks first, then those of
its fields. A value that the register hooks of a write change reaches the field
hooks. The post hooks already run in the order of the standard. Without the
macro the official code is compiled and each line keeps its number.

## Results on 25 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The four tests of the two groups fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_REG_HOOK_ORDER`.

[`ral_hook_controls.sv`](ral_hook_controls.sv) records a trace of the hooks and
of the user frontdoor of each map. Register `rg` has two 4-bit fields; the
register and its fields override the hook methods, and one callback is on the
register and one on the low field. In the traces `R` is the method of the
register, `C` its callback, `F` the method of a field, `D` the callback, `1` the
frontdoor, and the small letters the post hooks. The official release and the
compatible-mode build printed the same lines:

| Access | Official release | Fix mode |
|---|---|---|
| Write `3c` | `FDFRC1crdff`, fields saw `c` and `3` | `RCFDF1crdff`, fields saw `c` and `3` |
| Read | `FDFRC1crdff`, value `3c` | `RCFDF1crdff`, value `3c` |
| Write `3c`, which the register hook changes to `5a` | fields saw `c` and `3`, stored `5a` | fields saw `a` and `5`, stored `5a` |

The compatible-mode build serves as the reverted change. In mutations of the
fix, dropping the value that the register hooks set changed two lines, and
calling the register callbacks again after the field hooks changed nine.
Verilator 5.054 printed the same lines as kirimasim for the official release and
the fix-mode build.

The full-suite results for 0001 to 0088 are in
[PREDICTOR-TARGET](predictor-target.md#full-suite).

## Limits

- The field hooks still run when a register hook sets a status other than
  `UVM_IS_OK`; the access is abandoned after all the pre hooks, as before.
- A field that is accessed on its own does not call the register hooks, as in
  the official release.

## Reproduction

Prepare the builds as in [PREDICTOR-TARGET](predictor-target.md#reproduction).
The commands for `ral_hook_controls.sv` are there too.
