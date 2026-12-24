# M3 CORE FACTORY-NAME — creating and looking up types by name

[日本語](factory-name.ja.md) · [Patch 0037](../patches/0037-factory-name-lookup.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 8.3.1.5 says that `create_object_by_name` and
`create_component_by_name` generate an error and return null when the
factory does not recognize the requested name. UVM 2020.3.2 reports `BDTYP`
as a warning (group L034).

8.3.1.7.1 says that `find_override_by_type` and `find_override_by_name`
return the proxy of the object that would be created. Without an override,
UVM 2020.3.2 `find_override_by_type` returns the requested type, but
`find_override_by_name` returns null (group L033).

In the fix mode, [0037](../patches/0037-factory-name-lookup.patch) makes
`BDTYP` from the two creation methods an error, and they still return null.
`find_override_by_name` returns the type registered under the requested
name when no override applies, or null if there is none. The creation
methods fall back to that type already, so they create the same objects.
`BDTYP` for type aliases stays a warning. Without the macro the official
code is compiled and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The four tests of the groups fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_FACTORY_NAME`. The other 198 suite
tests that mention the factory or a lookup by name gave the same results
with the builds of 0001 to 0037 in both modes.

[`factory_name_controls.sv`](factory_name_controls.sv) creates an object
and a component by unregistered names, looks up registered and unregistered
names before and after a type override, and creates by a registered name.
The official release and the compatible-mode build printed the same lines:

| Step | Official release | Fix mode |
|---|---|---|
| Object by an unregistered name | null, `BDTYP` warning | null, `BDTYP` error |
| Component by an unregistered name | null, `BDTYP` warning | null, `BDTYP` error |
| `find_override_by_name` without an override | null | `plain_item` |
| `find_override_by_type` without an override | `plain_item` | `plain_item` |
| `find_override_by_name` of an unregistered name | null | null |
| Creation by a registered name | `plain_item` | `plain_item` |
| Both lookups with an override to `other_item` | `other_item` | `other_item` |
| `find_override_by_name` of the override type | null | `other_item` |
| Creation with the override | `other_item` | `other_item` |

A mutation that kept the warning changed only the two creation rows, and a
mutation that kept null changed only the two lookups without an override.

Verilator 5.054 printed the same lines as kirimasim for the official release
and the fix-mode build.

The full-suite results for 0001 to 0038 are in
[STREAM-WARN](stream-warn.md#full-suite).

## Limits

- A test that creates by an unknown name now sees `UVM_ERROR` and fails
  unless it expects the error.
- When no override applies, `debug_create_by_name` shows the type that a
  name resolves to. For an alias of `plain_item` it now shows `plain_item`;
  the official release showed the alias.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "v37$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-7]-*.patch
done
for lib in 2020.3.2 2020.3.2-v37compat 2020.3.2-v37fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=factory_name_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/factory_name_controls.sv | grep '^UT:'
done
```

The full-suite commands for 0001 to 0038 are in
[STREAM-WARN](stream-warn.md#reproduction).
