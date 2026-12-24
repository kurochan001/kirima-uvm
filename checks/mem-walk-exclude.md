# M3 RAL MEM-WALK-EXCLUDE — the resources that exclude a block from the walk

[日本語](mem-walk-exclude.ja.md) · [Patch 0073](../patches/0073-memory-walk-exclusion.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 E.6.2 says that `uvm_mem_walk_seq` does not test a block whose
full name matches a bit resource named `NO_REG_TESTS`, `NO_MEM_TESTS` or
`NO_MEM_WALK_TEST` in the `REG::` namespace. UVM 2020.3.2 checks
`NO_MEM_ACCESS_TEST` instead of `NO_MEM_WALK_TEST` for the block, although it
checks `NO_MEM_WALK_TEST` for each memory (group L155).

In the fix mode, [0073](../patches/0073-memory-walk-exclusion.patch) makes the
sequence check `NO_MEM_WALK_TEST` for the block. Without the macro the official
code is compiled and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The test of the group fails with the official release and the compatible-mode
build, and matched its expected output with `KIRIMA_UVM_FIX_ALL` or
`KIRIMA_UVM_FIX_MEM_WALK_EXCLUDE`.

In [`ral_mem_seq_controls.sv`](ral_mem_seq_controls.sv), described in
[MEM-SEQ-NAMES](mem-seq-names.md), each case builds a block with one memory of
four 8-bit locations behind a user frontdoor, sets one resource, runs
`uvm_mem_walk_seq` on the block, and counts the accesses of the frontdoor. The
official release and the compatible-mode build printed the same lines:

| Resource | Official release | Fix mode |
|---|---|---|
| None | 4 reads, 7 writes | the same |
| `NO_MEM_WALK_TEST` on the block | 4 reads, 7 writes | no access |
| `NO_MEM_ACCESS_TEST` on the block | no access | 4 reads, 7 writes |
| `NO_MEM_TESTS` or `NO_REG_TESTS` on the block | no access | the same |
| `NO_MEM_WALK_TEST` on the memory | no access | the same |
| `NO_MEM_ACCESS_TEST` on the memory | 4 reads, 7 writes | the same |

No case reported an error. The change is one resource name, and the
compatible-mode build compiles the official one, so it serves as the reverted
change. Verilator 5.054 printed the same lines as kirimasim for the official
release and the fix-mode build.

The full-suite results for 0001 to 0079 are in
[HDL-DEFAULT-INHERIT](hdl-default-inherit.md#full-suite).

## Limits

- A block excluded only from the access test is walked now. A test that relied
  on `NO_MEM_ACCESS_TEST` to skip the walk of a block needs `NO_MEM_WALK_TEST`.

## Reproduction

Prepare the builds as in
[HDL-DEFAULT-INHERIT](hdl-default-inherit.md#reproduction). The commands for
`ral_mem_seq_controls.sv` are there too.
