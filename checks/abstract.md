# M3 BUILD ABSTRACT — classes that are abstract where the standard says

[日本語](abstract.ja.md) · [Patch 0013](../patches/0013-abstract-classes.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 18.9.2.1 declares `uvm_vreg_cbs` as a class that can be
constructed. UVM 2020.3.2 declares it `virtual` and registers it with
`` `uvm_object_abstract_utils ``, so code that constructs it does not compile
(group L131).

C.2.3 gives `uvm_resource_base` one pure virtual method, `get_type_handle`.
UVM 2020.3.2 adds three: `m_value_type_name` and `m_value_as_string`, which it
uses to print a resource, and `set_priority`, kept for compatibility with UVM
1.2. A class derived as the standard describes, which implements only
`get_type_handle`, cannot be constructed (group L148).

In the fix mode, [0013](../patches/0013-abstract-classes.patch) declares
`uvm_vreg_cbs` without `virtual` and registers it with `` `uvm_object_utils ``.
The three methods of `uvm_resource_base` become virtual with defaults: the
two printing methods return `"?"`, as the comment on `convert2string` in the
official release describes, and `set_priority` sets the priority in the
resource pool, as `uvm_resource` does. Without the macro the official code is
compiled and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The 2 tests of the groups fail to compile with the official release and the
compatible-mode build. With `KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_ABSTRACT`,
both matched their expected output. The other 11 suite tests that use
`uvm_vreg_cbs` or derive from `uvm_resource_base` printed the same output in
both modes; one of them, on the order of a field callback, also fails with
the official release.

[`abstract_controls.sv`](abstract_controls.sv) constructs `uvm_vreg_cbs` and
derives a resource that implements only `get_type_handle` when it is built
without a define. Built with `-DABSTRACT_OFFICIAL`, it uses a derived callback
class and a resource that also implements the three methods with the bodies
the fix mode supplies. The official release and the compatible-mode build
with the define, and the fix-mode build both ways, printed the same lines:

| Step | Result |
|---|---|
| Construct the callback, create it through the factory and view it as a `uvm_callback` | All three succeed |
| Print a resource with `convert2string` | `(?) ?` |
| Put two resources with the same name in the pool | The first one put is found first |
| Raise the second to high priority | The second is found first |

Each of three mutations changed the output: when `set_priority` did nothing,
the first resource stayed first; when `uvm_vreg_cbs` stayed registered as
abstract, the factory reported `CREATE_ABSTRACT_OBJ`; and when
`m_value_type_name` returned an empty string, the printed resource changed.

Verilator 5.054 printed the same lines for the official release with the
define and for the fix-mode build without it.

The full-suite results for 0001 to 0017 are in
[PREDICTOR-NAME](predictor-name.md#full-suite).

## Limits

- The factory now creates `uvm_vreg_cbs` by type or by name in the fix mode,
  where the official release reports an error and returns `null`.
- The other non-standard pure virtual methods, in particular those that
  `uvm_coreservice_t` adds for the phase hopper, the test runner and the
  core state (group L156), are unchanged. Defaults for them would take part
  in starting UVM, so they need their own design.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "s13$mode" \
    patches/000[1-9]-*.patch patches/001[0-3]-*.patch
done
for run in 2020.3.2:-DABSTRACT_OFFICIAL 2020.3.2-s13compat:-DABSTRACT_OFFICIAL \
    2020.3.2-s13fix:-DABSTRACT_OFFICIAL 2020.3.2-s13fix:-DNONE; do
  src="$SUITE/third_party/uvm/${run%%:*}/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=abstract_controls "+incdir+$src" -DUVM_NO_DPI \
    "${run#*:}" "$src/uvm_pkg.sv" checks/abstract_controls.sv | grep '^UT:'
done
```

The full-suite commands for 0001 to 0017 are in
[PREDICTOR-NAME](predictor-name.md#reproduction).
