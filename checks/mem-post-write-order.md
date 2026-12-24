# M3 RAL MEM-POST-WRITE-ORDER — post_write of a memory after its callbacks

[日本語](mem-post-write-order.ja.md) · [Patch 0082](../patches/0082-memory-post-write-order.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 18.6.9.2 says that the registered callback methods are invoked
before the `post_write` method of a memory. UVM 2020.3.2 calls the method first,
so it cannot see or change the status that the callbacks set (group L118). For
`post_read` the official order already follows 18.6.9.4.

In the fix mode, [0082](../patches/0082-memory-post-write-order.patch) makes
`uvm_mem` call the `post_write` callbacks first and the method after them.
Without the macro the official code is compiled and each line keeps its number.

## Results on 25 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The test of the group fails with the official release and the compatible-mode
build, and matched its expected output with `KIRIMA_UVM_FIX_ALL` or
`KIRIMA_UVM_FIX_MEM_POST_WRITE_ORDER`.

In [`ral_hook_controls.sv`](ral_hook_controls.sv), described in
[REG-HOOK-ORDER](reg-hook-order.md), the `post_write` method of memory `mem`
(`m` in the traces) changes a failed status to `UVM_HAS_X`, and a callback (`k`)
can set `UVM_NOT_OK`. The official release and the compatible-mode build printed
the same lines:

| Access | Official release | Fix mode |
|---|---|---|
| Write, the callback fails it | `mk`, `UVM_NOT_OK` | `km`, `UVM_HAS_X` |
| Write without a failure | `mk`, `UVM_IS_OK` | `km`, `UVM_IS_OK` |
| Read | `km`, `UVM_IS_OK` | the same |

The compatible-mode build serves as the reverted change. A mutation that calls
the method both before and after the callbacks changed three lines. Verilator
5.054 printed the same lines as kirimasim for the official release and the
fix-mode build.

The full-suite results for 0001 to 0088 are in
[PREDICTOR-TARGET](predictor-target.md#full-suite).

## Limits

- None known.

## Reproduction

Prepare the builds as in [PREDICTOR-TARGET](predictor-target.md#reproduction).
The commands for `ral_hook_controls.sv` are there too.
