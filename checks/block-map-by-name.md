# M3 RAL BLOCK-MAP-BY-NAME — finding a map of a sub-block by name

[日本語](block-map-by-name.ja.md) · [Patch 0078](../patches/0078-block-map-by-name.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 18.1.3.13 says that `uvm_reg_block::get_map_by_name`, when no
map of the block has the name, searches the sub-blocks for a map of that name
and returns the first one found. UVM 2020.3.2 searches the maps of the block and
their submaps only, so a map of a sub-block that is not a submap of a map of the
block is not found (group L109).

In the fix mode, [0078](../patches/0078-block-map-by-name.patch) makes
`get_map_by_name` look through the maps of the sub-blocks, in the order of
`get_blocks` with `UVM_HIER`, when neither search finds the name. Without the
macro the official code is compiled and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The test of the group fails with the official release and the compatible-mode
build, and matched its expected output with `KIRIMA_UVM_FIX_ALL` or
`KIRIMA_UVM_FIX_BLOCK_MAP_BY_NAME`.

In [`ral_query_controls.sv`](ral_query_controls.sv), described in
[MEM-LOCATION-OFFSET](mem-location-offset.md), the root block has sub-blocks
`first` and `second`, `first` has a sub-block `deep`, and `first` and `second`
each have a map named `twin`. A map `sub` of `second` is a submap of the root
map, and `deep` also has a map `sub`. The official release and the
compatible-mode build printed the same lines:

| Lookup | Official release | Fix mode |
|---|---|---|
| Root: its map, and `sub` | found; `sub` of `second`, through the submap | the same |
| Root: a map of `first`, of `deep`, and `twin` | null, 3 warnings | found; `twin` of `first` |
| `first`: a map of `deep`, its own `twin`, a root map | null and 1 warning; found; null and 1 warning | found; found; null and 1 warning |

The compatible-mode build serves as the reverted change. A mutation that
searched only the direct sub-blocks was caught: the map of `deep` was not found
from the root. Verilator 5.054 printed the same lines as kirimasim for the
official release and the fix-mode build.

The full-suite results for 0001 to 0079 are in
[HDL-DEFAULT-INHERIT](hdl-default-inherit.md#full-suite).

## Limits

- The maps of the sub-blocks are searched after the submaps of the maps of the
  block, so a submap with the name is found first: in the first row the root
  found `sub` of `second` through its submap, not `sub` of `deep`.

## Reproduction

Prepare the builds as in
[HDL-DEFAULT-INHERIT](hdl-default-inherit.md#reproduction). The commands for
`ral_query_controls.sv` are there too.
