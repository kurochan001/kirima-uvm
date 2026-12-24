# M3 RAL BACKDOOR-CODEC — encode and decode of a user backdoor

[日本語](backdoor-codec.ja.md) · [Patch 0086](../patches/0086-backdoor-codec.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 18.11.2.7 and 18.11.2.8 say that the `encode` callbacks of a
user backdoor run in order of registration after the `pre_write` methods, that
the `decode` callbacks run in reverse order before the `post_read` methods, and
that the data passes through each of them in sequence. UVM 2020.3.2 gives each
callback a copy of the values and drops the result, so the callbacks have no
effect (groups L058 and L059).

In the fix mode, [0086](../patches/0086-backdoor-codec.patch) stores the values
that each callback returns in the register item, so the next callback, and then
the write or the `post_read` hooks, use them. Without the macro the official
code is compiled and each line keeps its number.

## Results on 25 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The four tests of the two groups fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_BACKDOOR_CODEC`.

In [`ral_backdoor_controls.sv`](ral_backdoor_controls.sv), described in
[BACKDOOR-INHERIT](backdoor-inherit.md), memory `mem` is written and read back
through a backdoor. The first callback adds 1 and flips `0f`, and the second
adds `10` and flips `f0`; `decode` does the reverse. The official release and
the compatible-mode build printed the same lines:

| Access of `20` | Official release | Fix mode |
|---|---|---|
| No callback | stored `20`, read `20` | the same |
| One callback | stored `20`, read `20` | stored `2e`, read `20` |
| Two callbacks | stored `20`, read `20` | stored `ce`, read `20` |
| Two callbacks, burst of `20 30 40` | stored `20 30 40` | stored `ce be ae`, read `20 30 40` |

In both builds the `pre_write` and `post_read` callbacks saw `20`. The
compatible-mode build serves as the reverted change. A mutation that stores only
the first value changed the burst line. Verilator 5.054 printed the same lines
as kirimasim for the official release and the fix-mode build.

The full-suite results for 0001 to 0088 are in
[PREDICTOR-TARGET](predictor-target.md#full-suite).

## Limits

- The callbacks run only in backdoors whose `write` and `read` call
  `do_pre_write` and `do_post_read`, as 19.5.2.6 and 19.5.2.7 describe.
- Code that worked around the official release by encoding the data elsewhere as
  well now encodes it twice.

## Reproduction

Prepare the builds as in [PREDICTOR-TARGET](predictor-target.md#reproduction).
The commands for `ral_backdoor_controls.sv` are there too.
