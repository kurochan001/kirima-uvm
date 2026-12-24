# M3 RAL HOOK-MAP — an address map that a pre hook changes

[日本語](hook-map.ja.md) · [Patch 0081](../patches/0081-hook-map.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 18.4.8.1, 18.4.8.3, 18.5.6.1, 18.5.6.3, 18.6.9.1 and 18.6.9.3
say that when a `pre_write` or `pre_read` hook modifies the address map, the
updated map is used to perform the operation. UVM 2020.3.2 chooses the local map
and the user frontdoor before it calls the hooks, so a frontdoor access still
goes through the map of the caller (groups L048 and L119).

In the fix mode, [0081](../patches/0081-hook-map.patch) makes `uvm_reg` and
`uvm_mem` check a frontdoor access again when a hook changed its map, and use
the local map and the user frontdoor of the new map. If the new map cannot reach
the register or the memory, the check reports its usual error and the access
ends with `UVM_NOT_OK`. The backdoor branches already read the map after the
hooks. Without the macro the official code is compiled and each line keeps its
number.

## Results on 25 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The three tests of the two groups fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_HOOK_MAP`.

In [`ral_hook_controls.sv`](ral_hook_controls.sv), described in
[REG-HOOK-ORDER](reg-hook-order.md), register `rg` and memory `mem` are in two
maps, and each map has a user frontdoor with its own storage. A callback changes
the map to the second one, or to a map without the register. The official
release and the compatible-mode build printed the same lines:

| Access through the first map | Official release | Fix mode |
|---|---|---|
| Register read, redirected by a register callback | first frontdoor, `5a` | second frontdoor, `77` |
| Register write, redirected by a register callback | stored in the first | stored in the second |
| Field read, redirected by a field callback | first frontdoor | second frontdoor |
| Register read and write, redirected to a map without the register | first frontdoor, `UVM_IS_OK` | no frontdoor, `UVM_NOT_OK`, 1 warning and 1 error each |
| Memory write and read, redirected by a callback | first frontdoor | second frontdoor |

A read through the second map without a redirection used the second frontdoor
and reported nothing in both builds. The compatible-mode build serves as the
reverted change. In mutations of the fix, leaving out the check changed eight
lines, and going on after a failed check stopped the run with a null handle at
the first map without the register. Verilator 5.054 printed the same lines as
kirimasim for the official release and the fix-mode build.

The full-suite results for 0001 to 0088 are in
[PREDICTOR-TARGET](predictor-target.md#full-suite).

## Limits

- Only a change of the map is checked again. A hook that only changes the door
  from backdoor to frontdoor is not checked again, as before.
- A field access that does not go through the register, which needs an
  individually accessible field, a bus with byte enables and no user frontdoor,
  still uses the map chosen before the hooks. The tests and the controls do not
  cover it.

## Reproduction

Prepare the builds as in [PREDICTOR-TARGET](predictor-target.md#reproduction).
The commands for `ral_hook_controls.sv` are there too.
