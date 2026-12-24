# M3 READ RELEVANT-LIMIT — the limit on wait_for_relevant

[日本語](relevant-limit.ja.md) · [Patch 0107](../patches/0107-relevant-limit.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 15.3.2.21 says that `set_max_zero_time_wait_relevant_count`
sets how often `wait_for_relevant` can be called in zero time before an error.
UVM 2020.3.2 does not count the first call of a time step, except at time 0.
Later in the simulation it therefore allows one call more than at time 0 (group
I025).

In the fix mode, [0107](../patches/0107-relevant-limit.patch) counts every call.
Without the macro the official code is compiled and each line keeps its number.

## Results on 25 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The test of the group fails with the official release and the compatible-mode
build, and matched its expected output with `KIRIMA_UVM_FIX_ALL` or
`KIRIMA_UVM_FIX_RELEVANT_LIMIT`.

[`read_base_controls.sv`](read_base_controls.sv) starts a sequence that never
becomes relevant and counts the calls up to the error. The official release and
the compatible-mode build printed the same lines:

| Limit | Time | Official release | Fix mode |
|---|---|---|---|
| 3 | 0 | 4 | 4 |
| 3 | later | 5 | 4 |
| 1 | later | 3 | 2 |
| 10 | later | 12 | 11 |
| 0 | later | 2 | 1 |

A sequence that let time pass in its third or fourth call and was relevant
afterwards got no error in any build. The compatible-mode build serves as the
reverted change. A mutation that counts each call twice changed seven lines.
Verilator 5.054 printed the same lines as kirimasim for the official release and
for the fix-mode build.

The full-suite results for 0001 to 0110 are in
[PAYLOAD-SETTERS](payload-setters.md#full-suite).

## Reproduction

Prepare the builds as in [PAYLOAD-SETTERS](payload-setters.md#reproduction). The
commands for `read_base_controls.sv` are there too.
