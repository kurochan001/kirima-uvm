# M3 RAL MEM-LOCATION-OFFSET — the offset of a memory location

[日本語](mem-location-offset.ja.md) · [Patch 0068](../patches/0068-memory-location-offset.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 18.6.4.15 says that `uvm_mem::get_offset` returns the base
offset of the specified location in an address map. UVM 2020.3.2 ignores the
location and returns the offset of location 0, although `get_address` adds the
location for the external address (group L010).

In the fix mode, [0068](../patches/0068-memory-location-offset.patch) adds the
address units of the location in the local map of the memory, as the accesses of
the map compute them: the location times the bytes of a location divided by the
bytes of an address unit, or the location itself when a location is narrower
than an address unit. Without the macro the official code is compiled and each
line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The five tests of the group fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_MEM_LOCATION_OFFSET`.

[`ral_query_controls.sv`](ral_query_controls.sv) prints the offsets of locations
0, 1 and 3 of memories in maps with several address units. A report catcher
counts the warnings and errors of each case. The official release and the
compatible-mode build printed the same lines:

| Memory and map | Official release | Fix mode |
|---|---|---|
| 8-bit locations, byte map | `10 10 10` | `10 11 13` |
| 32-bit locations, byte map with a 4-byte bus | `40 40 40` | `40 44 4c` |
| 32-bit locations, map with 4-byte address units | `10 10 10` | `10 11 13` |
| 8-bit locations, map with 4-byte address units | `40 40 40` | `40 41 43` |
| 16-bit locations in a submap, asked through the root map | `8 8 8` | `8 a e` |

In both builds `get_address` gave the same addresses, and `get_offset` without
arguments gave the offset of location 0. The compatible-mode build serves as the
reverted change. A mutation that added the location without converting it to
address units was caught in the second and fifth rows. Verilator 5.054 printed
the same lines as kirimasim for the official release and the fix-mode build.

The full-suite results for 0001 to 0079 are in
[HDL-DEFAULT-INHERIT](hdl-default-inherit.md#full-suite).

## Limits

- For a memory whose locations are narrower than an address unit, `get_address`
  still gives every location the address of location 0 (`2040 2040` for
  locations 1 and 3 in the fourth row), while `get_offset` now gives one address
  unit per location, as the accesses do.
- An offset outside the memory is not reported, as before.

## Reproduction

Prepare the builds as in
[HDL-DEFAULT-INHERIT](hdl-default-inherit.md#reproduction). The commands for
`ral_query_controls.sv` are there too.
