# M3 CORE ABSTRACT-PARENT — an abstract component without a parent

[日本語](abstract-parent.ja.md) · [Patch 0047](../patches/0047-abstract-component-null-parent.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 8.2.5.1.2 says that `create_component` of
`uvm_abstract_component_registry` reports an error and returns null, since an
abstract class cannot be constructed. UVM 2020.3.2 puts the full name of the
parent into that error message, so with a null parent it stops on a null
handle before the error is reported (group L075).

In the fix mode, [0047](../patches/0047-abstract-component-null-parent.patch)
names a null parent `null` in the message, as the messages of
`uvm_registry_common` do. The method then reports the error and returns
null. The message is unchanged when there is a parent. Without the macro the
official code is compiled and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The test of the group stops on a null handle with the official release and
the compatible-mode build, and matched its expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_ABSTRACT_PARENT`. The other 263 suite
tests that use abstract registries or create components through the factory
gave the same results with the builds of 0001 to 0047 in both modes.

[`abstract_parent_controls.sv`](abstract_parent_controls.sv) asks a factory
to create an abstract component through its registry with no override, first
with a parent and then without one. The official release and the
compatible-mode build printed the same lines:

| Request | Official release | Fix mode |
|---|---|---|
| With the parent `holder` | one error, null, no constructor, `parent holder` in the message | the same |
| Without a parent | stops on a null handle at line 327 of `uvm_registry.svh` | one error, null, no constructor, `parent null` in the message |

When we inverted the condition of the fix-mode macro, the first request named
its parent `null` and the second stopped on a null handle.

Verilator 5.054 printed the same lines as kirimasim for the official release
and the fix-mode build. With the official release it also stopped on a null
pointer in the second request; it names line 330, where the call of
`` `uvm_error `` ends.

The full-suite results for 0001 to 0051 are in
[PHASE-WAIT](phase-wait.md#full-suite).

## Limits

- The message cannot tell a parent named `null` from no parent.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "g47$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-9]-*.patch patches/004[0-7]-*.patch
done
for lib in 2020.3.2 2020.3.2-g47compat 2020.3.2-g47fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=abstract_parent_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/abstract_parent_controls.sv | grep '^UT:'
done
```

The full-suite commands for 0001 to 0051 are in
[PHASE-WAIT](phase-wait.md#reproduction).
