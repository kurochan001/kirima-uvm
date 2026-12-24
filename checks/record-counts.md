# M3 TEXT RECORD-COUNTS — the number of streams and recorders

[日本語](record-counts.ja.md) · [Patch 0101](../patches/0101-record-counts.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 7.1.4.2 and 7.2.5.2 say that `get_streams` and `get_recorders`
return the size of the queue that they fill. Both are declared as
`function unsigned`, which in SystemVerilog is a one-bit result. UVM 2020.3.2
uses this declaration, so the methods return only the lowest bit of the size
(group I017).

In the fix mode, [0101](../patches/0101-record-counts.patch) declares both as
`int unsigned`. They are not virtual, so no subclass has to change. Without the
macro the official code is compiled and each line keeps its number.

## Results on 25 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The test of the group fails with the official release and the compatible-mode
build, and matched its expected output with `KIRIMA_UVM_FIX_ALL` or
`KIRIMA_UVM_FIX_RECORD_COUNTS`.

[`read_base_controls.sv`](read_base_controls.sv) opens streams in one database
and recorders in one stream. The official release and the compatible-mode build
printed the same lines:

| Entries in the queue | Official release returns | Fix mode returns |
|---|---|---|
| 0 | 0 | 0 |
| 1 | 1 | 1 |
| 2 | 0 | 2 |
| 3 | 1 | 3 |
| 4 (streams) | 0 | 4 |

The compatible-mode build serves as the reverted change. A mutation that
returned two bits changed the line for four streams. Verilator 5.054 printed the
same lines as kirimasim for the official release and for the fix-mode build.

The full-suite results for 0001 to 0110 are in
[PAYLOAD-SETTERS](payload-setters.md#full-suite).

## Limits

- The declaration differs from the printed one, which cannot return the size.

## Reproduction

Prepare the builds as in [PAYLOAD-SETTERS](payload-setters.md#reproduction). The
commands for `read_base_controls.sv` are there too.
