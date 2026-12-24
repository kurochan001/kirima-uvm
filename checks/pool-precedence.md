# M3 CORE POOL-PRECEDENCE — the precedence of lookups by name

[日本語](pool-precedence.ja.md) · [Patch 0043](../patches/0043-resource-pool-precedence.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 C.2.4.4.4 says that `get_by_name` of `uvm_resource_pool`
returns the matching resource with the highest precedence, and C.2.4.5 says
that a higher precedence outranks a lower one in lookups by name. UVM
2020.3.2 sorts the resources with the internal `sort_by_precedence_q`, which
puts the lowest precedence first, and returns the first match. It therefore
returns the matching resource with the lowest precedence (group L062).

In the fix mode, [0043](../patches/0043-resource-pool-precedence.patch) makes
`sort_by_precedence_q` put the highest precedence first and keep the queue
order among equal precedences, as the standard `sort_by_precedence` does.
`get_by_name` is its only caller. The methods built on `get_by_name`, such as
`uvm_resource#(T)::get_by_name` and `uvm_resource_db#(T)::read_by_name`,
change with it; the library itself uses them only to test whether a resource
exists. Without the macro the official code is compiled and each line keeps
its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The two tests of the group fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_POOL_PRECEDENCE`. The other 122 suite
tests that use precedence, `get_by_name`, `read_by_name`, the resource
database or the configuration database gave the same results with the builds
of 0001 to 0043 in both modes.

[`pool_precedence_controls.sv`](pool_precedence_controls.sv) sets five
resources named `knob` with the values 1 to 5. Values 1, 2, 3 and 5 are
visible in `top.*` with the precedences 5, 9, 9 and 2, and value 4 only in
`other.*` with the precedence 20. The official release and the
compatible-mode build printed the same lines:

| Lookup in `top.leaf` | Official release | Fix mode |
|---|---|---|
| `get_by_name` | 5, the lowest precedence | 2, the first of the highest |
| `read_by_name` of `uvm_resource_db` | 5 | 2 |
| `get_by_name` in `other.leaf` | 4 | 4 |
| `get_by_type` | 1, the first in the queue | 1 |
| `sort_by_precedence` of `lookup_name` | 2 3 1 5 | 2 3 1 5 |

Verilator 5.054 printed the same lines as kirimasim for the official release
and the fix-mode build.

The full-suite results for 0001 to 0046 are in
[CB-NEXT](cb-next.md#full-suite).

## Limits

- Code that relied on `get_by_name` or `read_by_name` returning the lowest
  precedence gets the highest in the fix mode. The configuration database
  already selects the highest precedence with `get_highest_precedence`.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "b43$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-9]-*.patch patches/004[0-3]-*.patch
done
for lib in 2020.3.2 2020.3.2-b43compat 2020.3.2-b43fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=pool_precedence_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/pool_precedence_controls.sv | grep '^UT:'
done
```

The full-suite commands for 0001 to 0046 are in
[CB-NEXT](cb-next.md#reproduction).
