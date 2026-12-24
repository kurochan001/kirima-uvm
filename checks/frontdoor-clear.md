# M3 READ FRONTDOOR-CLEAR — removing the frontdoor of a register

[日本語](frontdoor-clear.ja.md) · [Patch 0114](../patches/0114-frontdoor-clear.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 18.4.5.1 says that `get_frontdoor` returns null if a register
has no user-defined frontdoor. 18.4.5.2 does not say what `set_frontdoor` does
with null. In UVM 2020.3.2 the method of `uvm_mem` removes the frontdoor, while
the one of `uvm_reg` accesses the null handle, which stops the simulation (group
I002).

In the fix mode, [0114](../patches/0114-frontdoor-clear.patch) removes the
frontdoor of a register too. Without the macro the official code is compiled and
each line keeps its number.

## Results on 25 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The four tests of the group fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_FRONTDOOR_CLEAR`.

[`frontdoor_clear_controls.sv`](frontdoor_clear_controls.sv) gives a register in
two maps two frontdoors, and another register and a memory a third one. The
official release and the compatible-mode build printed the same four lines and
stopped with a null handle access at the first `set_frontdoor(null)` of a
register. In the fix mode:

| Step | Result |
|---|---|
| Null for the memory | removed, as in the official release |
| Null for the register in one map | removed there; the frontdoor in the other map stayed and was used by a write |
| Null for the other register | removed |
| A frontdoor for the first register again | returned and used by a write |

The compatible-mode build serves as the reverted change. A mutation that ignores
null changed three lines. Verilator 5.054 printed the same lines as kirimasim
for the official release and for the fix-mode build.

The full-suite results for 0001 to 0117 are in
[EVENT-POOL-DEFAULTS](event-pool-defaults.md#full-suite).

## Reproduction

Prepare the builds as in
[EVENT-POOL-DEFAULTS](event-pool-defaults.md#reproduction). The commands for
`frontdoor_clear_controls.sv` are there too.
