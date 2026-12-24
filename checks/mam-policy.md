# M3 RAL MAM-POLICY — allocation mode and locality of memory regions

[日本語](mam-policy.ja.md) · [Patch 0092](../patches/0092-memory-manager-policy.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 18.12.2.1 says that the GREEDY mode of `uvm_mem_mam` consumes
new, previously unallocated memory and that the THRIFTY mode reuses previously
released memory as much as possible. 18.12.2.2 says that the NEARBY locality
puts new regions next to existing regions. UVM 2020.3.2 ignores both settings
and takes any free place that the policy object allows (groups L009, L115, L116
and L117).

In the fix mode, [0092](../patches/0092-memory-manager-policy.patch) makes the
manager remember the memory that it has released. `request_region` asks the
policy object for these places, in this order:

1. a place that suits the mode and, with NEARBY, touches a region in use;
2. a place that suits the mode;
3. with NEARBY, a place that touches a region in use;
4. any free place, as in the official release.

A place suits GREEDY when none of it was released before, and THRIFTY when no
free place reuses more released memory. The constraints of the policy object
always hold. Without the macro the official code is compiled and each line keeps
its number.

## Results on 25 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The eight tests of the four groups fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_MAM_POLICY`.

[`ral_mam_controls.sv`](ral_mam_controls.sv) makes 40 requests for each
property, each in a manager of its own, and counts the regions that have it. The
official release and the compatible-mode build printed the same lines. In the
fix mode, all 40 regions had the property in every case:

| Property | Official release | Fix mode |
|---|---|---|
| GREEDY: in the unused end of the space | 8 | 40 |
| THRIFTY: in released memory | 6 | 40 |
| THRIFTY: over the larger of two released ranges that are both too small | 4 | 40 |
| THRIFTY: in two released neighbors, in memory released twice, after `release_all_regions` | 1, 1, 0 | 40 each |
| NEARBY: beside a region, beside the outer end of two regions, before a region at the end | 0, 1, 2 | 40 each |
| NEARBY and GREEDY: on the side that was not released | 1 | 40 |
| NEARBY and GREEDY: apart from two released sides | 25 | 40 |
| GREEDY and THRIFTY with a policy that takes multiples of 8 | 11, 3 | 40 each |
| THRIFTY after `reconfigure` | 0 | 40 |

Both builds returned a region when no memory was unused, when NEARBY had no
region to touch, and when the policy excluded all released memory, and returned
null with one error for a request that did not fit. Without released memory and
with BROAD, the fix-mode build took the same random places as the official
release. The compatible-mode build serves as the reverted change. In five
mutations of the fix, leaving out the mode changed ten lines, leaving out the
joint step for NEARBY four, keeping the first partial reuse two, and allowing
the places between the suitable ranges or forgetting `release_all_regions` one
each. A sixth, which counts memory released several times more than once,
changed one line. Verilator 5.054 picks other random places. There the official
release counted 0 to 19 of 40 on the lines of the table, and the fix-mode build
printed the same lines as with kirimasim.

The full-suite results for 0001 to 0093 are in
[FIELD-BYTE-LANES](field-byte-lanes.md#full-suite).

## Limits

- The memory manager of a `uvm_mem` uses GREEDY and BROAD, so in the fix mode
  requests after a release get other random places than in the official release.
- When the mode and NEARBY do not agree on a place, the mode comes first. The
  standard does not order them.
- The policy object is randomized again when a preferred place does not meet its
  constraints, so its `pre_randomize` can run more than once for a request.

## Reproduction

Prepare the builds as in [FIELD-BYTE-LANES](field-byte-lanes.md#reproduction).
The commands for `ral_mam_controls.sv` are there too.
