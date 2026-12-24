# M3 RAL MEM-SEQ-NAMES — the default names of the single-memory sequences

[日本語](mem-seq-names.ja.md) · [Patch 0072](../patches/0072-memory-sequence-names.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 E.5.1.3 and E.6.1.3.1 give the default names
`"uvm_mem_single_access_seq"` and `"uvm_mem_single_walk_seq"` to the
constructors of `uvm_mem_single_access_seq` and `uvm_mem_single_walk_seq`. UVM
2020.3.2 uses `"uam_mem_single_access_seq"` and `"uvm_mem_walk_seq"` (groups
L152 and L153).

In the fix mode, [0072](../patches/0072-memory-sequence-names.patch) gives the
two constructors the default names of the standard. Without the macro the
official code is compiled and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The two tests of the two groups fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_MEM_SEQ_NAMES`.

[`ral_mem_seq_controls.sv`](ral_mem_seq_controls.sv) prints the names of the
four memory sequences constructed without a name and of one constructed with a
name. The official release printed `uam_mem_single_access_seq` and
`uvm_mem_walk_seq` for the two single-memory sequences, and the fix mode printed
`uvm_mem_single_access_seq` and `uvm_mem_single_walk_seq`. The block sequences
kept `uvm_mem_access_seq` and `uvm_mem_walk_seq`, and the given name was kept.
The compatible-mode build printed the same lines as the official release and
serves as the reverted change. Verilator 5.054 printed the same lines as
kirimasim for the official release and the fix-mode build.

The full-suite results for 0001 to 0079 are in
[HDL-DEFAULT-INHERIT](hdl-default-inherit.md#full-suite).

## Limits

- None known. The block sequences create their single-memory sequences with
  names of their own, which are unchanged.

## Reproduction

Prepare the builds as in
[HDL-DEFAULT-INHERIT](hdl-default-inherit.md#reproduction). The commands for
`ral_mem_seq_controls.sv` are there too.
