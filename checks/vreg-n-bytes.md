# M3 RAL VREG-N-BYTES — the width of a virtual register in bytes

[日本語](vreg-n-bytes.ja.md) · [Patch 0076](../patches/0076-vreg-byte-width.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 18.9.1.2.9 says that the width of a virtual register is always
a multiple of the width of the memory locations that implement it. UVM 2020.3.2
`uvm_vreg::get_n_bytes` returns the bytes of the declared bits only (group
L060).

In the fix mode, [0076](../patches/0076-vreg-byte-width.patch) makes
`get_n_bytes` round the bytes of the declared bits up to a multiple of the bytes
of a memory location once the virtual register is implemented. Before that it
returns the bytes of the declared bits. The number of memory locations and the
minimum increment, which the library computes from `get_n_bytes`, do not change.
Without the macro the official code is compiled and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The two tests of the group fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_VREG_N_BYTES`.

[`ral_vreg_controls.sv`](ral_vreg_controls.sv) prints the bytes, the number of
memory locations and the increment of virtual registers. A report catcher counts
the warnings and errors of each case. The official release and the
compatible-mode build printed the same lines:

| Virtual register | Official release | Fix mode |
|---|---|---|
| 24 bits, not implemented | 3 bytes | the same |
| 24 bits in 16-bit locations | 3 bytes, 2 locations, increment 2 | 4 bytes, 2 locations, increment 2 |
| 32 bits in 16-bit locations | 4 bytes, 2 locations, increment 2 | the same |
| 8 bits in 32-bit locations | 1 byte, 1 location, increment 1 | 4 bytes, 1 location, increment 1 |

The compatible-mode build serves as the reverted change. A mutation that rounded
down was caught: the 24-bit register had 2 bytes and 1 location, and the 8-bit
register 0 bytes. Verilator 5.054 printed the same lines as kirimasim for the
official release and the fix-mode build.

The full-suite results for 0001 to 0079 are in
[HDL-DEFAULT-INHERIT](hdl-default-inherit.md#full-suite).

## Limits

- None known.

## Reproduction

Prepare the builds as in
[HDL-DEFAULT-INHERIT](hdl-default-inherit.md#reproduction). The commands for
`ral_vreg_controls.sv` are there too.
