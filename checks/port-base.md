# M3 CORE PORT-BASE — port type names, the relationship check and the default index

[日本語](port-base.ja.md) · [Patch 0039](../patches/0039-port-base-names-checks-index.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 5.5.2.5 says that `uvm_port_base::get_type_name` returns
the generic names `"uvm_port"`, `"uvm_export"` or `"uvm_implementation"`
when a derived class does not return a concrete type. UVM 2020.3.2 returns
`"port"`, `"export"` and `"implementation"` (group L027).

5.5.2.14 says that a `check_connection_relationships` setting of 0 disables
the relationship check and any other value enables it. UVM 2020.3.2 enables
the check whenever the setting exists, whatever its value (group L071).

5.5.2.13 says that `set_default_index` selects the implementation used when
an interface method is called. UVM 2020.3.2 stores the index, but the
interface methods keep calling the implementation chosen when the bindings
were resolved (group L084).

In the fix mode, [0039](../patches/0039-port-base-names-checks-index.patch)
returns the generic names, treats a setting of 0 as disabled, and makes
`set_default_index` also select the implementation when the index is in
range. The TLM port, export and imp classes return concrete names, so their
names do not change. Without the macro the official code is compiled and
each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The four tests of the groups fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_PORT_BASE`. The other 52 suite tests
that use `uvm_port_base`, exports, `get_if`, the relationship setting or the
connection debug methods gave the same results with the builds of 0001 to
0039 in both modes.

[`port_base_controls.sv`](port_base_controls.sv) prints the type names of a
port, an export and an implementation of a class derived directly from
`uvm_port_base`, and of a TLM export. It connects three ports to a remote
implementation without the setting, with 0 and with 1, and counts the
connection warnings that the report server counts. It then connects an
export to two implementations and calls `put` after `set_default_index(1)`
and `set_default_index(0)`. The official release and the compatible-mode
build printed the same lines:

| Step | Official release | Fix mode |
|---|---|---|
| Names of the derived class | `port`, `export`, `implementation` | `uvm_port`, `uvm_export`, `uvm_implementation` |
| Name of the TLM export | `uvm_blocking_put_export` | `uvm_blocking_put_export` |
| Connection without the setting | 0 warnings | 0 warnings |
| Connection with 0 | 1 warning | 0 warnings |
| Connection with 1 | 1 warning | 1 warning |
| `put` with index 1 | calls the first implementation | calls the second |
| `put` with index 0 again | calls the first implementation | calls the first |

A mutation that ignored the value of the setting changed only the row for
0, and a mutation that only stored the index changed only the two `put`
rows.

Verilator 5.054 printed the same lines as kirimasim for the official release
and the fix-mode build.

The full-suite results for 0001 to 0046 are in
[CB-NEXT](cb-next.md#full-suite).

## Limits

- Code that compares the type name of a plain port with `"port"`,
  `"export"` or `"implementation"` sees the generic names in the fix mode.
- `set_default_index` with an index out of range only stores it, as before.
  Calls then go to the implementation selected last.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "x39$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-9]-*.patch
done
for lib in 2020.3.2 2020.3.2-x39compat 2020.3.2-x39fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=port_base_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/port_base_controls.sv | grep '^UT:'
done
```

The full-suite commands for 0001 to 0046 are in
[CB-NEXT](cb-next.md#reproduction).
