# M3 READ PREDICTOR-STATUS — failed words of a wide register

[日本語](predictor-status.ja.md) · [Patch 0106](../patches/0106-predictor-status.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 19.3.2.1 says that `uvm_reg_predictor` updates the mirror with
the observed data, and 17.2.2.1 says that a status other than `UVM_IS_OK` marks
a failed operation. For a register that takes several bus words, UVM 2020.3.2
keeps only the status of the first word. If a later word fails, the predictor
still writes its data to the mirror and publishes `UVM_IS_OK` (group I035).

In the fix mode, [0106](../patches/0106-predictor-status.patch) uses the first
status that is not `UVM_IS_OK` for the whole operation. The mirror then keeps
its value, as it already did when the first word failed. Without the macro the
official code is compiled and each line keeps its number.

## Results on 25 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The test of the group fails with the official release and the compatible-mode
build, and matched its expected output with `KIRIMA_UVM_FIX_ALL` or
`KIRIMA_UVM_FIX_PREDICTOR_STATUS`.

[`read_reg_controls.sv`](read_reg_controls.sv) sends three 8-bit words for a
24-bit register, with 19 combinations of `UVM_IS_OK`, `UVM_NOT_OK` and
`UVM_HAS_X` in which at least one word is `UVM_IS_OK`. The official release and
the compatible-mode build printed the same lines:

| Words | Official release: mirror, published status | Fix mode |
|---|---|---|
| All `UVM_IS_OK` | updated, `UVM_IS_OK` | the same |
| First word failed (10 cases) | kept, status of the first word | the same |
| First word `UVM_IS_OK`, a later one failed (8 cases) | updated, `UVM_IS_OK` | kept, first failed status |

The compatible-mode build serves as the reverted change. Letting the last word
decide changed 12 lines, and looking only for `UVM_NOT_OK` changed six.
Verilator 5.054 printed the same lines as kirimasim for the official release and
for the fix-mode build.

The full-suite results for 0001 to 0110 are in
[PAYLOAD-SETTERS](payload-setters.md#full-suite).

## Reproduction

Prepare the builds as in [PAYLOAD-SETTERS](payload-setters.md#reproduction). The
commands for `read_reg_controls.sv` are there too.
