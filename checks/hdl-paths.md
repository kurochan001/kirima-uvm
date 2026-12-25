# M3 RAL HDL-PATHS-WARNING — paths that cannot be accessed

[日本語](hdl-paths.ja.md) · [Patch 0132](../patches/0132-hdl-paths-warning.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 E.7 says that `uvm_reg_mem_hdl_paths_seq` issues a warning for
an HDL path that the simulator cannot access, that it does not check finer
permissions such as reading, and that it needs no reads or writes of the DUT.
UVM 2020.3.2 reports errors instead, two for a register and one for a memory,
and it also reads every path of a register.

In the fix mode, [0132](../patches/0132-hdl-paths-warning.patch) only checks
whether a path can be accessed and issues one warning, with the id and the text
of the official message. Its macro is `KIRIMA_UVM_FIX_HDL_PATHS_WARNING`.

## Results on 25 December 2026

One test of the suite covers this. It needs access to HDL signals, so the ledger
lists it for Verilator only. With Verilator 5.054 on macOS arm64 with the seeds
1 and 73 and the VPI backend of the suite, it fails with the official release
and the compatible-mode build and passes with the fix build.

[`hdl_paths_controls.sv`](hdl_paths_controls.sv) runs the sequence on a block
whose paths exist and on one with missing paths: a register with two slices, a
memory and a register in a sub-block. The backend counts the calls.

| Block | Official release | Fix mode |
|---|---|---|
| Existing paths | 2 checks, 1 read, no message | 2 checks, no read, no message |
| Missing paths | 5 checks, 4 reads, 7 errors | 5 checks, no read, 4 warnings, one for each path |

A run for a design abstraction without paths checked nothing in both builds, and
no run took simulation time. The compatible-mode build printed the same lines as
the official release.

The compatible-mode build serves as the reverted change. We also broke the fix
in three ways: reading the paths, adding the official errors and reporting an
error. The output changed each time.

[The page of 0135](config-field.md#full-suite) has the full suite.

## Limits

- A testbench that relied on the errors of this sequence to fail a run has to
  look for the warnings.
- We used the VPI backend of the suite, not the DPI code that UVM has for
  commercial simulators.
