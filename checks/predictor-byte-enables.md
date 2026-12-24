# M3 RAL PREDICTOR-BYTE-ENABLES — byte enables of a wide register

[日本語](predictor-byte-enables.ja.md) · [Patch 0091](../patches/0091-predictor-byte-enables.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 19.3.2.1 lets `uvm_reg_predictor` collect the bus operations of
a register before it updates the mirror, and 19.1.2.5 gives each operation its
own byte enables. UVM 2020.3.2 applies the byte enables of the last operation to
the whole register, so the mirror takes bytes that no operation enabled and
misses bytes that an earlier one enabled (group L138).

In the fix mode, [0091](../patches/0091-predictor-byte-enables.patch) collects
the byte enables of all operations at the places of their data, and samples and
predicts the register with them. Without the macro the official code is compiled
and each line keeps its number.

## Results on 25 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The test of the group fails with the official release and the compatible-mode
build, and matched its expected output with `KIRIMA_UVM_FIX_ALL` or
`KIRIMA_UVM_FIX_PREDICTOR_BYTE_ENABLES`.

In [`ral_bus_controls.sv`](ral_bus_controls.sv), described in
[MEM-BUS-KIND](mem-bus-kind.md), the predictor observes a 32-bit register with
four 8-bit fields on a 2-byte bus. The mirror starts at `11223344`. The official
release and the compatible-mode build printed the same lines:

| Observed | Official release: mirror, enables sampled | Fix mode: mirror, enables sampled |
|---|---|---|
| Write of `ddccbbaa`, bytes 0 and 3 enabled | `1122bb44`, `2` | `dd2233aa`, `9` |
| The same, higher address first | `112233aa`, `1` | `dd2233aa`, `9` |
| Read of `9988ffee`, bytes 0 and 1 enabled | `11223344`, `0` | `1122ffee`, `3` |
| Write of `44332211`, every enable set | `44332211`, `ff` | `44332211`, `f` |
| Write of a 16-bit register, byte 1 enabled | `6622`, `2` | the same |

The compatible-mode build serves as the reverted change. In mutations of the
fix, leaving the enables at the lowest bytes changed three lines, and keeping
the enables of the previous access changed one. Verilator 5.054 printed the same
lines as kirimasim for the official release and the fix-mode build.

The full-suite results for 0001 to 0093 are in
[FIELD-BYTE-LANES](field-byte-lanes.md#full-suite).

## Limits

- A field of several bytes is predicted as a whole when its first byte is
  enabled, as before.

## Reproduction

Prepare the builds as in [FIELD-BYTE-LANES](field-byte-lanes.md#reproduction).
The commands for `ral_bus_controls.sv` are there too.
