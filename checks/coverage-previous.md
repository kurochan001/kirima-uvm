# M3 RAL COVERAGE-PREVIOUS — the value that set_coverage returns

[日本語](coverage-previous.ja.md) · [Patch 0070](../patches/0070-coverage-previous-models.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 18.1.4.5, 18.4.7.6 and 18.6.8.5 say that `set_coverage` of a
block, a register and a memory returns the sum of the coverage models whose
measurements were on before the call. UVM 2020.3.2 returns the models that are
on after the call (groups L110, L112, L122 and L124).

In the fix mode, [0070](../patches/0070-coverage-previous-models.patch) makes
the three methods keep the models that were on when they were called and return
them. The models that they turn on, and the calls of a block on its registers,
memories and blocks, are unchanged. Without the macro the official code is
compiled and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The four tests of the four groups fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_COVERAGE_PREVIOUS`.

In [`ral_query_controls.sv`](ral_query_controls.sv), described in
[MEM-LOCATION-OFFSET](mem-location-offset.md), a register has the models
`UVM_CVR_REG_BITS` (1) and `UVM_CVR_FIELD_VALS` (4), a memory and the blocks
have `UVM_CVR_ADDR_MAP` (2), and each line is one sequence of calls. The
official release and the compatible-mode build printed the same lines:

| Calls | Official release | Fix mode |
|---|---|---|
| Register: bits, all, none, none | `1 5 0 0` | `0 1 5 0` |
| Memory: all, field values, address map | `2 0 2` | `0 2 0` |
| Root block: all, bits; then the child block: none | `2 0 0` | `0 2 0` |

The models that were on after each call were the same in both builds. The
compatible-mode build serves as the reverted change. A mutation that returned
the requested models was caught in all three rows. Verilator 5.054 printed the
same lines as kirimasim for the official release and the fix-mode build.

The full-suite results for 0001 to 0079 are in
[HDL-DEFAULT-INHERIT](hdl-default-inherit.md#full-suite).

## Limits

- A block returns its own models only, not those of its registers and memories,
  as in the official release.

## Reproduction

Prepare the builds as in
[HDL-DEFAULT-INHERIT](hdl-default-inherit.md#reproduction). The commands for
`ral_query_controls.sv` are there too.
