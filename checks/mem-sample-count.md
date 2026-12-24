# M3 RAL MEM-SAMPLE-COUNT — one coverage sample for each memory location

[日本語](mem-sample-count.ja.md) · [Patch 0083](../patches/0083-memory-sample-count.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 18.6.8.6 says that a memory calls `sample` whenever it is read
or written, after the operation has completed. After a frontdoor access, UVM
2020.3.2 samples every location of the access and one more after it, in the
memory and in its block (group L111).

In the fix mode, [0083](../patches/0083-memory-sample-count.patch) ends the two
loops at the last location of the access. Without the macro the official code is
compiled and each line keeps its number.

## Results on 25 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The test of the group fails with the official release and the compatible-mode
build, and matched its expected output with `KIRIMA_UVM_FIX_ALL` or
`KIRIMA_UVM_FIX_MEM_SAMPLE_COUNT`.

In [`ral_hook_controls.sv`](ral_hook_controls.sv), described in
[REG-HOOK-ORDER](reg-hook-order.md), a memory of 16 locations records the
offsets that it samples, and its block counts its samples. The official release
and the compatible-mode build printed the same lines:

| Access | Official release | Fix mode |
|---|---|---|
| Write location 2 | 2 and 3, block 2 | 2, block 1 |
| Read location 15, the last one | 15 and 16, block 2 | 15, block 1 |
| Burst write of three from 4 | 4 to 7, block 4 | 4 to 6, block 3 |
| Burst read of two from 4 | 4 to 6, block 3 | 4 and 5, block 2 |

The compatible-mode build serves as the reverted change. A mutation that samples
only the first location of an access changed the two burst lines. Verilator
5.054 printed the same lines as kirimasim for the official release and the
fix-mode build.

The full-suite results for 0001 to 0088 are in
[PREDICTOR-TARGET](predictor-target.md#full-suite).

## Limits

- The official release samples a memory after frontdoor accesses only, and the
  patch keeps that.

## Reproduction

Prepare the builds as in [PREDICTOR-TARGET](predictor-target.md#reproduction).
The commands for `ral_hook_controls.sv` are there too.
