# M3 CORE POOL-LOOKUP — the lookups of the resource pool

[日本語](pool-lookup.ja.md) · [Patch 0040](../patches/0040-resource-pool-lookups.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 C.2.4.4.1, C.2.4.4.5, C.2.4.4.7 and C.2.4.4.8 declare
`lookup_name`, `lookup_type`, `lookup_regex` and `lookup_scope` of
`uvm_resource_pool` as virtual. UVM 2020.3.2 declares them without
`virtual`, so an override in a derived pool is not called through a
`uvm_resource_pool` handle (group L150).

C.2.4.4.1 says that `lookup_name` issues a warning when no resources match
and `rpterr` is 1. UVM 2020.3.2 only runs the spelling check, which reports
an info, when the name is unknown. It reports nothing when the name is
known but no scope or type matches (group L149).

In the fix mode, [0040](../patches/0040-resource-pool-lookups.patch) makes
the four lookups virtual. `lookup_name` reports `UVM/RSRC/NO_MATCH` as a
warning when `rpterr` is 1 and no resource matches a name that is not
empty. The library calls `lookup_name` with `rpterr` 0, so its own lookups
report nothing new. Without the macro the official code is compiled and
each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The two tests of the groups fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_POOL_LOOKUP`. The other 42 suite
tests that use the resource pool or its lookups gave the same results with
the builds of 0001 to 0040 in both modes, apart from the test of
[PORT-BASE](port-base.md) L071 in the fix mode.

[`pool_lookup_controls.sv`](pool_lookup_controls.sv) calls the four lookups
of a derived pool through a `uvm_resource_pool` handle. It then calls
`lookup_name` on a pool with one resource and counts the warnings and the
spelling check infos of each call. The official release and the
compatible-mode build printed the same lines:

| Call | Official release | Fix mode |
|---|---|---|
| Four lookups through the base handle | no override called | all four overrides called |
| Matching name and scope | 1 found, no reports | the same |
| Unknown name, `rpterr` 1 | spelling info | warning and spelling info |
| Unknown name, `rpterr` 0 | no reports | no reports |
| Known name, other scope, `rpterr` 1 | no reports | warning |
| Known name, other scope, `rpterr` 0 | no reports | no reports |
| Empty name, `rpterr` 1 | no reports | no reports |

A mutation without `virtual` called no override, and a mutation that
ignored `rpterr` also warned for the two quiet calls.

Verilator 5.054 printed the same lines as kirimasim for the official release
and the fix-mode build.

The full-suite results for 0001 to 0046 are in
[CB-NEXT](cb-next.md#full-suite).

## Limits

- A derived pool whose lookups have other signatures no longer compiles in
  the fix mode, since its methods now override virtual methods.
- `get_by_name` still reports only the spelling check. C.2.4.4.4 says only
  that `rpterr` controls whether errors are reported, and no suite test
  fails on it.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "y40$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-9]-*.patch patches/0040-*.patch
done
for lib in 2020.3.2 2020.3.2-y40compat 2020.3.2-y40fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=pool_lookup_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/pool_lookup_controls.sv | grep '^UT:'
done
```

The full-suite commands for 0001 to 0046 are in
[CB-NEXT](cb-next.md#reproduction).
