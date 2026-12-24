# M3 BUILD TYPE-ID — factory proxies of four abstract classes

[日本語](type-id.ja.md) · [Patch 0016](../patches/0016-abstract-type-ids.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 8.2.2 requires every class derived from `uvm_object` in the
UVM package to declare a proxy named `type_id`. For an abstract class it is
an abstract registry, with the class name for a class without parameters
and without a name for a parameterized class. UVM 2020.3.2 declares none in
`uvm_transaction`, `uvm_report_server`, `uvm_subscriber` and `uvm_sequence`,
so `uvm_transaction::type_id` and `uvm_report_server::type_id` do not
exist, and `uvm_subscriber #(T)::type_id` and `uvm_sequence #(REQ, RSP)::type_id`
are those of `uvm_component` and `uvm_sequence_base` (group L011).

In the fix mode, [0016](../patches/0016-abstract-type-ids.patch) declares
`type_id`, `get_type` and `get_object_type` in the four classes with the
internal macros that `` `uvm_object_abstract_utils `` and its relatives use.
`get_type_name` is unchanged. Without the macro the official code is
compiled and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The 4 tests of the group fail to compile with the official release and the
compatible-mode build. With `KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_TYPE_ID`,
all 4 matched their expected output. The other 14 suite tests that use the
`type_id` or `get_type` of these classes, or `get_object_type`, gave the same
results in both modes.

[`type_id_controls.sv`](type_id_controls.sv) uses the `type_id` of the four
classes when it is built without a define. Built with `-DTYPE_ID_OFFICIAL`,
it names the same registry specializations directly. For each class it
prints the registry name, overrides the registry with a derived class and
creates an object through it. The official release and the compatible-mode
build with the define, and the fix-mode build both ways, printed the same
lines:

| Step | Result |
|---|---|
| Registry names | `uvm_transaction`, `uvm_report_server`, and no name for the two parameterized classes |
| Create through each registry after an override | An object of the derived class |

Each of two mutations changed the output: naming the registries of the two
classes without parameters `uvm_object` changed their names and stopped the
creation of the transaction with a fatal error, and a named registry for
`uvm_subscriber` changed its name.

Verilator 5.054 printed the same lines for the official release with the
define and for the fix-mode build without it.

The full-suite results for 0001 to 0017 are in
[PREDICTOR-NAME](predictor-name.md#full-suite).

## Limits

- A class derived from one of the four without its own registration macro
  now inherits `type_id`, `get_type` and `get_object_type` from it.
  `get_object_type` then returns the abstract proxy of the class above it
  instead of the proxy found by its type name. For example,
  `uvm_default_report_server::get_type()` returns the proxy of
  `uvm_report_server` in the fix mode, where the official release reports
  `NOTYPID` and returns `null`; `uvm_default_report_server` has no
  registration of its own in either mode.
- The fix mode registers the four classes, and each specialization of the
  two parameterized ones, when the simulation starts. With kirimasim this
  changes the random values of objects created later: three MAM tests that
  fail in both modes fail with other values
  ([full suite](predictor-name.md#full-suite)). The compatible mode is
  unaffected.
- Other library classes may lack `type_id` too. We fixed only the four the
  suite tests.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "y16$mode" \
    patches/000[1-9]-*.patch patches/001[0-6]-*.patch
done
for run in 2020.3.2:-DTYPE_ID_OFFICIAL 2020.3.2-y16compat:-DTYPE_ID_OFFICIAL \
    2020.3.2-y16fix:-DTYPE_ID_OFFICIAL 2020.3.2-y16fix:-DNONE; do
  src="$SUITE/third_party/uvm/${run%%:*}/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=type_id_controls "+incdir+$src" -DUVM_NO_DPI \
    "${run#*:}" "$src/uvm_pkg.sv" checks/type_id_controls.sv | grep '^UT:'
done
```

The full-suite commands for 0001 to 0017 are in
[PREDICTOR-NAME](predictor-name.md#reproduction).
