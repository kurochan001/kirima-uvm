# M2 VIRTUAL — the built-in register test sequence is a virtual class

[日本語](virtual.ja.md) · [Patch 0005](../patches/0005-built-in-seq-virtual.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 E.8.1 declares `uvm_reg_mem_built_in_seq` as a
`virtual class`. A test selects the predefined tests in a derived class. B.2.1.2
provides `` `uvm_object_abstract_utils `` to register a virtual class with the
factory.

UVM 2020.3.2 declares the class without `virtual` and registers it with
`` `uvm_object_utils ``, so code can construct it directly, and the factory
creates it by type or by name.

In the fix mode, [0005](../patches/0005-built-in-seq-virtual.patch) declares the
class `virtual` and registers it with `` `uvm_object_abstract_utils ``. Derived
classes are declared and created as before. Without the macro the official
code is compiled and each line keeps its number.

This fix rejects code that the official release accepts. A testbench that
constructs `uvm_reg_mem_built_in_seq` itself no longer compiles in the fix
mode, and one that creates it through the factory gets `null` and an error
unless an override names a derived class. Enable `KIRIMA_UVM_FIX_ALL` or
`KIRIMA_UVM_FIX_VIRTUAL` only for code that follows E.8.1.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The [pinned test](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/tests/uE/test_builtin_dispatcher_virtual_class_rejects_direct_construction.sv)
constructs the class directly and expects a compile error. The official
release and the compatible-mode build accepted it. With `KIRIMA_UVM_FIX_ALL`
or `KIRIMA_UVM_FIX_VIRTUAL`, kirimasim reported that it cannot create an
instance of the virtual class `uvm_reg_mem_built_in_seq` at the line of the
construction. The other 28 suite tests that use the class derive from it.
They printed the same `UT:` lines in all three builds.

[`virtual_controls.sv`](virtual_controls.sv) uses only code that compiles in
both modes.

| Step | Official, and compatible mode | Fix mode |
|---|---|---|
| Create a derived class through its own `type_id` | Created; `tests` is all ones | Same |
| `type_id::create` without an override | A `uvm_reg_mem_built_in_seq` | `null`, with `UVM/ABST_RGTRY/CREATE_ABSTRACT_OBJ` and, on kirimasim, `FCTTYP` |
| Create by name without an override | A `uvm_reg_mem_built_in_seq` | `null`, with `UVM/ABST_RGTRY/CREATE_ABSTRACT_OBJ` |
| `type_id::create` with a type override to the derived class | The derived class | Same |
| Registered type name | `uvm_reg_mem_built_in_seq` | Same |

Verilator 5.054 built the controls with the official release and the
fix-mode build. With the official release it printed the same `UT:` lines as
kirimasim. With the fix-mode build it differed only in the second step, where
it reported `CREATE_ABSTRACT_OBJ` without `FCTTYP`: the registry casts the
`null` result to the requested type, and the cast succeeds on Verilator but
fails on kirimasim. The handle is `null` on both.

On the full suite, the builds of 0001 to 0007 were compared with the
official release and with the fix-mode build of 0001 to 0003
([details](map.md#full-suite)). The compatible-mode build matched the official
release in verdicts, reasons and the whole output. In the fix mode 0005
changed only the target test, which now matches.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "v5$mode" \
    patches/0001-field-op-flags.patch patches/0002-field-write-mask.patch \
    patches/0003-run-test-abort-order.patch patches/0004-reg-fifo-construction.patch \
    patches/0005-built-in-seq-virtual.patch
done
for lib in 2020.3.2 2020.3.2-v5compat 2020.3.2-v5fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=virtual_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/virtual_controls.sv | grep '^UT:'
done
```

The full-suite commands for patches 0001 to 0007 are in [MAP](map.md#reproduction).
