# M3 READ HDL-ANCESTORS — default design abstractions of ancestors

[日本語](hdl-ancestors.ja.md) · [Patch 0109](../patches/0109-hdl-ancestors.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 18.4.6.9 and 18.6.7.9 say that, if no design abstraction is
given, the full HDL path of a register or a memory uses the default abstraction
of each ancestor block for its part. UVM 2020.3.2 takes the default of the
nearest parent and uses it for all ancestors (group I032).

In the fix mode, `get_full_hdl_path` of registers, memories and blocks passes
the omitted abstraction on to the parent block with
[0109](../patches/0109-hdl-ancestors.patch), so each block uses its own default.
An abstraction that the caller gives is still used everywhere. Register files do
not change: 18.3.4.5 gives them one default, that of the nearest register file
or block, for the whole path. Without the macro the official code is compiled
and each line keeps its number.

## Results on 25 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The test of the group and the last open test of the [HDL-API](hdl-api.md) group
L003 fail with the official release and the compatible-mode build, and matched
their expected output with `KIRIMA_UVM_FIX_ALL`. With
`KIRIMA_UVM_FIX_HDL_ANCESTORS` alone the test of I032 matched. The test of L003
also calls `get_slices` and needs `KIRIMA_UVM_FIX_HDL_API`.

[`read_reg_controls.sv`](read_reg_controls.sv) nests three blocks `top`, `mid`
and `low` and a register file, each with one path for `RTL` and one for `GATES`.
The official release and the compatible-mode build printed the same lines:

| Defaults set | Path of | Official release | Fix mode |
|---|---|---|---|
| none | register in `low` | `top_r.mid_r.low_r.r_r` | the same |
| `mid` GATES | register in `low` | `top_r.mid_r.low_r.r_r` | `top_r.mid_g.low_g.r_g` |
| `mid` GATES, `low` RTL | register in `low` | `top_r.mid_r.low_r.r_r` | `top_r.mid_g.low_r.r_r` |
| the same, register file GATES | register in the file | `top_g.mid_g.low_g.rf_g.i_g` | the same |

In the second row, `low` has the default of `mid` because of
[HDL-DEFAULT-INHERIT](hdl-default-inherit.md).

Memories and blocks followed the same rule as registers. The register file, and
the register in it, used one abstraction for the whole path. With an explicit
abstraction all builds gave the same paths. The compatible-mode build serves as
the reverted change. A mutation in which blocks, registers and memories ignore
an explicit abstraction changed five lines. Verilator 5.054 printed the same
lines as kirimasim for the official release and for the fix-mode build.

The full-suite results for 0001 to 0110 are in
[PAYLOAD-SETTERS](payload-setters.md#full-suite).

## Limits

- A register in a register file uses the default of the register file for all
  ancestor blocks, as in the official release. 18.4.6.9 also asks for the
  default of each block there, which 18.3.4.5 does not provide for.
- Backdoor accesses that use HDL paths go to other signals than before if a
  block and its parent have different defaults.

## Reproduction

Prepare the builds as in [PAYLOAD-SETTERS](payload-setters.md#reproduction). The
commands for `read_reg_controls.sv` are there too.
