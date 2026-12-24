# M3 RECORD FLUSH-SETTINGS — the settings that flush restores

[日本語](flush-settings.ja.md) · [Patch 0096](../patches/0096-flush-settings.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 says that these settings return to their default after `flush`:
the indentation of table and tree printers, the separators of tree and line
printers (16.2.10.3 to 16.2.12.3), the threshold of comparers (16.3.6), the
default radix of recorders (16.4.2.3) and the recursion policy of copiers
(16.6.3). UVM 2020.3.2 leaves them out (groups L045, L097, L100, L107 and L108).
In the other direction, the type check of comparers should keep its value
(16.3.4.2), but `flush` sets it to 1, so `set_check_type(0)` has no effect on
`compare`.

`sprint`, `copy` and `compare` call `flush` before each top-level object
(5.3.6.1, 5.3.8.1 and 5.3.9.1). If this call restored the settings, no setting
made before `sprint` could take effect. In the fix mode,
[0096](../patches/0096-flush-settings.patch) therefore separates the two cases:
`flush` called by the user restores the settings, and the calls inside the
library keep them. Neither changes the type check. Without the macro the
official code is compiled and each line keeps its number.

## Results on 25 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The six tests of the five groups fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_FLUSH_SETTINGS`.

[`base_policy_controls.sv`](base_policy_controls.sv) changes the settings, uses
each policy and then calls `flush`. The official release and the compatible-mode
build printed the same lines:

| Observation | Official release | Fix mode |
|---|---|---|
| Settings used by two calls of `sprint` in a row | yes | yes |
| After `flush`: tree indentation and separators | `4`, `[]` | `2`, `{}` |
| After `flush`: line separators, table indentation | `<>`, `5` | `{}`, `2` |
| Threshold 0 during `compare`, after `flush` | 0, 0 | 0, 1 |
| `compare` of two types after `set_check_type(0)` | different | equal |
| Shallow policy of a copier after `flush` | kept | default |
| Default radix of a recorder after `flush` | `UVM_DEC` | `UVM_HEX` |

An override of `flush` ran once for each `sprint` in both builds. The
compatible-mode build serves as the reverted change. In mutations of the fix,
restoring the settings in the calls of the library changed seven lines, never
restoring them after the first `sprint` five, and setting the type check two.
Verilator 5.054 printed the same 27 lines as kirimasim for the official release
and for the fix-mode build.

The full-suite results for 0001 to 0100 are in
[CORE-SERVICE-BASE](core-service-base.md#full-suite).

## Limits

- The standard makes no difference between the two kinds of calls. Read
  literally, it would discard every setting before `sprint`, `copy` and
  `compare`.
- A subclass that calls `super.flush()` from its own methods restores the
  settings, like a call by the user.

## Reproduction

Prepare the builds as in [CORE-SERVICE-BASE](core-service-base.md#reproduction).
The commands for `base_policy_controls.sv` are there too.
