# M3 READ REGION-END — the first offset after a memory region

[日本語](region-end.ja.md) · [Patch 0105](../patches/0105-region-end.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 18.12.7.2.8 to 18.12.7.2.13 describe accesses to a location of
a memory region by its offset within the region. In UVM 2020.3.2, `read`,
`write`, `peek` and `poke` of `uvm_mem_region` reject only offsets greater than
the length. The offset equal to the length reaches the first location after the
region, which can belong to another region (group I030).

In the fix mode, [0105](../patches/0105-region-end.patch) gives this offset the
official error and the status `UVM_NOT_OK`, as larger offsets do. Without the
macro the official code is compiled and each line keeps its number.

## Results on 25 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The test of the group fails with the official release and the compatible-mode
build, and matched its expected output with `KIRIMA_UVM_FIX_ALL` or
`KIRIMA_UVM_FIX_REGION_END`.

[`read_reg_controls.sv`](read_reg_controls.sv) reserves a region of four
locations with another region directly after it. The official release and the
compatible-mode build printed the same lines:

| Offset | Official release | Fix mode |
|---|---|---|
| 0 to 3 | four accesses with `UVM_IS_OK` | the same |
| 4 | `UVM_IS_OK`, the next region was overwritten | `UVM_NOT_OK`, four errors, the next region kept its value |
| 5 | `UVM_NOT_OK`, four errors | the same |

A burst write of two locations succeeded at offset 2 and was rejected at offset
3 in all builds. The compatible-mode build serves as the reverted change. A
mutation that rejects one offset more changed the line for offset 3. Verilator
5.054 printed the same lines as kirimasim for the official release and for the
fix-mode build.

The full-suite results for 0001 to 0110 are in
[PAYLOAD-SETTERS](payload-setters.md#full-suite).

## Reproduction

Prepare the builds as in [PAYLOAD-SETTERS](payload-setters.md#reproduction). The
commands for `read_reg_controls.sv` are there too.
