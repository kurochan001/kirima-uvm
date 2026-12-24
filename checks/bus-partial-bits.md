# M3 RAL BUS-PARTIAL-BITS — the bits that a bus operation transfers

[日本語](bus-partial-bits.ja.md) · [Patch 0090](../patches/0090-bus-partial-bits.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 19.1.2.4 says that `n_bits` of a `uvm_reg_bus_op` is the number
of bits of the value of the register item that the operation transfers. UVM
2020.3.2 counts whole bytes, so the last operation of a 20-bit memory location
on an 8-bit bus reports 8 bits instead of 4 (group L054).

In the fix mode, [0090](../patches/0090-bus-partial-bits.patch) leaves out the
unused bits of the last byte of a register or of a memory location. The byte
enables and the data do not change. Without the macro the official code is
compiled and each line keeps its number.

## Results on 25 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The two tests of the group fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_BUS_PARTIAL_BITS`.

In [`ral_bus_controls.sv`](ral_bus_controls.sv), described in
[MEM-BUS-KIND](mem-bus-kind.md), a register and a memory of 20 or 16 bits are
written and read. The official release and the compatible-mode build printed the
same lines:

| `n_bits` of each operation | Official release | Fix mode |
|---|---|---|
| 20 bits, 1-byte bus | 8, 8, 8 | 8, 8, 4 |
| 20 bits, 2-byte bus | 16, 8 | 16, 4 |
| 20 bits, 4-byte bus | 24 | 20 |
| Burst write of two 20-bit locations, 4-byte bus | 32, 16 | 32, 12 |
| 16 bits, 2-byte bus | 16 | the same |

The register and the memory gave the same numbers, and every read returned the
value written. The compatible-mode build serves as the reverted change. A
mutation that corrects every operation instead of the last one changed nine
lines. Verilator 5.054 printed the same lines as kirimasim for the official
release and the fix-mode build.

The full-suite results for 0001 to 0093 are in
[FIELD-BYTE-LANES](field-byte-lanes.md#full-suite).

## Limits

- Adapters that divide `n_bits` by 8 to get a number of bytes must round up.
- Accesses of a field alone are counted in whole bytes, as before.

## Reproduction

Prepare the builds as in [FIELD-BYTE-LANES](field-byte-lanes.md#reproduction).
The commands for `ral_bus_controls.sv` are there too.
