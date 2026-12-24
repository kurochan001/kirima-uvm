# M3 DPI GLOB-PLUS — the + of simplified patterns without DPI

[日本語](glob-plus.ja.md) · [Patch 0095](../patches/0095-glob-plus.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 F.3.3.1 says that `+` in the simplified notation of
`uvm_is_match` stands for one or more characters. The DPI code of UVM 2020.3.2
follows this. The SystemVerilog code that `UVM_NO_DPI` and `UVM_REGEX_NO_DPI`
select matches `+` only with itself (group L157).

In the fix mode, [0095](../patches/0095-glob-plus.patch) replaces each `+` with
`?*`, which that code already supports. Expressions between slashes are regular
expressions, which it does not support, and are left alone. Without the macro
the official code is compiled and each line keeps its number.

## Results on 25 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The test of the group fails with the official release and the compatible-mode
build, and matched its expected output with `KIRIMA_UVM_FIX_ALL` or
`KIRIMA_UVM_FIX_GLOB_PLUS`.

[`base_event_controls.sv`](base_event_controls.sv) matches 15 pairs of a pattern
and a string. The official release and the compatible-mode build printed the
same lines:

| Pattern | Strings | Official release | Fix mode |
|---|---|---|---|
| `a+b` | `ab`, `aXb`, `a+b` | 0, 0, 1 | 0, 1, 1 |
| `+` | empty, `x` | 0, 0 | 0, 1 |
| `a+` | `a`, `abc` | 0, 0 | 0, 1 |
| `+a` | `ba` | 0 | 1 |
| `a++b` | `aXb`, `aXYb` | 0, 0 | 0, 1 |
| `a+*b` | `aXb` | 0 | 1 |
| `a?b` and `a*b` | `aXb` and `ab` | 1, 1 | the same |
| `/a+b/` | `/a+b/`, `/aXb/` | 1, 0 | the same |

The compatible-mode build serves as the reverted change. In mutations of the
fix, letting `+` match nothing changed four lines, and replacing it between
slashes changed one. Verilator 5.054 printed the same 48 lines as kirimasim for
the fix-mode build.

The full-suite results for 0001 to 0100 are in
[CORE-SERVICE-BASE](core-service-base.md#full-suite).

## Limits

- Without DPI, regular expressions between slashes are still compared as
  simplified patterns.
- The other two DPI cases (L067) read the command line, which the library cannot
  do without DPI. They are not library faults.

## Reproduction

Prepare the builds as in [CORE-SERVICE-BASE](core-service-base.md#reproduction).
The commands for `base_event_controls.sv` are there too.
