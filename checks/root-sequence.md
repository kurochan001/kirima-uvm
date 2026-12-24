# M3 READ ROOT-SEQUENCE — the root of a sequence without a parent

[日本語](root-sequence.ja.md) · [Patch 0112](../patches/0112-root-sequence.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 14.1.2.12 and 14.1.2.13 describe the root sequence, and
14.2.3.1 says that a sequence without a parent sequence is a root sequence. In
UVM 2020.3.2, `get_root_sequence` of such a sequence returns null and
`get_root_sequence_name` an empty string (group I004).

In the fix mode, [0112](../patches/0112-root-sequence.patch) returns the
sequence itself and its name. Without the macro the official code is compiled
and each line keeps its number.

## Results on 25 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The two tests of the group fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_ROOT_SEQUENCE`.

[`base_limit_controls.sv`](base_limit_controls.sv) builds a chain of three
sequences and an item. The official release and the compatible-mode build
printed the same lines:

| Object | Official release | Fix mode |
|---|---|---|
| Sequence without a parent | null, empty name | itself and its name |
| Sequence whose parent was removed | null, empty name | itself and its name |
| Child, its child, and the item of that child | the first sequence of the chain | the same |
| Item without a parent | null, empty name | the same |

The compatible-mode build serves as the reverted change. A mutation in which
every sequence is its own root changed four lines. Verilator 5.054 printed the
same 34 lines as kirimasim for the fix-mode build.

The full-suite results for 0001 to 0117 are in
[EVENT-POOL-DEFAULTS](event-pool-defaults.md#full-suite).

## Limits

- Code that tests the result for null to find a root sequence has to compare it
  with the sequence, or use `get_parent_sequence`.

## Reproduction

Prepare the builds as in
[EVENT-POOL-DEFAULTS](event-pool-defaults.md#reproduction). The commands for
`base_limit_controls.sv` are there too.
