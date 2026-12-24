# M3 RAL VREG-FIELD-POST-ORDER — post methods of a virtual field

[日本語](vreg-field-post-order.ja.md) · [Patch 0087](../patches/0087-vreg-field-post-order.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 18.10.5.2 and 18.10.5.4 say that the registered callback
methods are invoked before the `post_write` and `post_read` methods of a virtual
field. When a virtual field is accessed on its own, UVM 2020.3.2 calls the
method first (group L133). Accesses through the virtual register already follow
the standard.

In the fix mode, [0087](../patches/0087-vreg-field-post-order.patch) makes
`uvm_vreg_field::write` and `uvm_vreg_field::read` call the callbacks first and
the method after them. Without the macro the official code is compiled and each
line keeps its number.

## Results on 25 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The test of the group fails with the official release and the compatible-mode
build, and matched its expected output with `KIRIMA_UVM_FIX_ALL` or
`KIRIMA_UVM_FIX_VREG_FIELD_POST_ORDER`.

In [`ral_hook_controls.sv`](ral_hook_controls.sv), described in
[REG-HOOK-ORDER](reg-hook-order.md), virtual field `vf` has a post method (`m`
in the traces) and a callback (`k`). The official release and the
compatible-mode build printed the same lines:

| Access | Official release | Fix mode |
|---|---|---|
| Write and read of the field | `mk`, `mk` | `km`, `km` |
| Write and read of the virtual register | `km`, `km` | the same |

The stored and returned values were the same in both builds. The compatible-mode
build serves as the reverted change. A mutation that leaves out the method
changed the two lines of the field. Verilator 5.054 printed the same lines as
kirimasim for the official release and the fix-mode build.

The full-suite results for 0001 to 0088 are in
[PREDICTOR-TARGET](predictor-target.md#full-suite).

## Limits

- None known.

## Reproduction

Prepare the builds as in [PREDICTOR-TARGET](predictor-target.md#reproduction).
The commands for `ral_hook_controls.sv` are there too.
