# M3 RAL MEM-BUS-KIND — the kind of the bus operations of a burst

[日本語](mem-bus-kind.ja.md) · [Patch 0089](../patches/0089-memory-bus-kind.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 19.1.2.1 says that the kind of a `uvm_reg_bus_op` is READ or
WRITE. For a memory burst, UVM 2020.3.2 passes `UVM_BURST_READ` or
`UVM_BURST_WRITE` to the adapter with each bus operation, so an adapter that
compares the kind with `UVM_WRITE` turns a burst write into reads (group L053).

In the fix mode, [0089](../patches/0089-memory-bus-kind.patch) gives each bus
operation of a burst the kind `UVM_READ` or `UVM_WRITE`. The register item keeps
its burst kind. Without the macro the official code is compiled and each line
keeps its number.

## Results on 25 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The two tests of the group fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_MEM_BUS_KIND`.

[`ral_bus_controls.sv`](ral_bus_controls.sv) records every operation that the
adapter gets and keeps the bytes that the enabled lanes write. A memory of
16-bit locations is on a 2-byte bus. The official release and the
compatible-mode build printed the same lines:

| Access | Official release | Fix mode |
|---|---|---|
| Little-endian burst write and read of two locations | burst kinds | `UVM_WRITE` and `UVM_READ` |
| Big-endian burst write and read of two locations | burst kinds | `UVM_WRITE` and `UVM_READ` |
| Single write and read | `UVM_WRITE` and `UVM_READ` | the same |

The addresses and the data of the bursts were the same in both builds, and every
burst read returned the values written. The single accesses of the big-endian
map differ in their data, which is the fix of [ENDIAN](endian.md). The
compatible-mode build serves as the reverted change. A mutation that maps only
`UVM_WRITE` to a write changed eight lines. Verilator 5.054 printed the same
lines as kirimasim for the official release and the fix-mode build.

The full-suite results for 0001 to 0093 are in
[FIELD-BYTE-LANES](field-byte-lanes.md#full-suite).

## Limits

- On a big-endian map, use the macro together with `KIRIMA_UVM_FIX_ENDIAN`. The
  official release reverses the bytes of operations of the kind `UVM_WRITE`, and
  without ENDIAN that then includes burst writes. The builds with every fix are
  not affected.
- Adapters that test for the burst kinds no longer see them.

## Reproduction

Prepare the builds as in [FIELD-BYTE-LANES](field-byte-lanes.md#reproduction).
The commands for `ral_bus_controls.sv` are there too.
