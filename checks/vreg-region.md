# M3 RAL VREG-REGION — the memory region of a dynamic virtual register array

[日本語](vreg-region.ja.md) · [Patch 0077](../patches/0077-vreg-region.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages) · [N5 checks](n5.md)

## What changed

IEEE 1800.2-2020 18.12.7.2.7 says that `uvm_mem_region::get_virtual_registers`
returns the virtual register array implemented in the region. 18.9.1.1.5 says
that such a region cannot be released with `uvm_mem_mam::release_region`, only
with `uvm_vreg::release_region`. 18.9.1.1.3 says that `uvm_vreg::implement`
without a memory keeps the memory, the base offset and the increment of the
array and changes only its size. UVM 2020.3.2 never records the array in the
region, the memory manager releases the region of an implemented array, and
`implement` without a memory reports an error (groups L114, L132 and L134).

In the fix mode, [0077](../patches/0077-vreg-region.patch) makes `implement` and
`allocate` record the array in the region that they give it, and
`uvm_vreg::release_region` remove it before it releases the region. The memory
manager reports an error and keeps a region that implements an array.
`implement` without a memory, on an implemented array, uses its memory, base
offset and increment; it frees the old region before it reserves the new one, so
the two may overlap, and reserves the old range again if the new one cannot be
reserved. Without the macro the official code is compiled and each line keeps
its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The three tests of the three groups fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_VREG_REGION`.

In [`ral_vreg_controls.sv`](ral_vreg_controls.sv), described in
[VREG-N-BYTES](vreg-n-bytes.md), array `a` of two 16-bit registers is
implemented at offset 0 of the 8-bit memory `m` with increment 2, array `b` is
allocated at offset 16 by a policy that fixes the offset, and array `s` is
static in memory `n`. The official release and the compatible-mode build printed
the same lines:

| Step | Official release | Fix mode |
|---|---|---|
| Owners of the regions of `a`, `b` and `s` | none | `a`, `b` and `s` |
| The manager releases the region of `a` | released, 1 region left | 1 error, 2 regions |
| `a.implement(3)` | 1 error, size 2 | size 3, offset 0, increment 2 |
| `a.implement(1)` | 1 error, size 2 | size 1, owner `a` |
| `a.implement(4)` over a reserved range | 1 error, size 2 | 2 errors, size 1, owner `a` |
| `a` moves to `n` | moved, 1 error for the region already released | moved, no report |
| `a.release_region()`, then `a.implement(2)` | 1 error for the resize | the same |

A plain region reserved and released through the manager was released in both
builds. The compatible-mode build serves as the reverted change. Two mutations
were caught: when the release kept the owner, the manager refused the releases
of `a` itself; and without the second reservation, the blocked resize left `a`
without a region. Verilator 5.054 printed the same lines as kirimasim for the
official release and the fix-mode build.

The full-suite results for 0001 to 0079 are in
[HDL-DEFAULT-INHERIT](hdl-default-inherit.md#full-suite).

## Limits

- `uvm_mem_mam::release_all_regions` still releases every region, including
  those of virtual register arrays, which the standard describes as a forced
  release.
- The error of the manager has no file and line, since a new message macro would
  move the line numbers of the library.

## Reproduction

Prepare the builds as in
[HDL-DEFAULT-INHERIT](hdl-default-inherit.md#reproduction). The commands for
`ral_vreg_controls.sv` are there too.
