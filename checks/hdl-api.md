# M3 HDL-API — the constructor and slice accessors of an HDL path

[日本語](hdl-api.ja.md) · [Patch 0010](../patches/0010-hdl-path-concat-methods.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 17.2.3.3 gives `uvm_hdl_path_concat` a constructor
`new(string name = "unnamed")`, `set_slices`, which initializes the slices of
the path, and `get_slices`, which returns them.

UVM 2020.3.2 has the implicit constructor without arguments, `set` where the
standard has `set_slices`, `add_slice`, `add_path` and the public `slices`
array. Code that names the instance or calls `set_slices` or `get_slices`
does not compile.

In the fix mode, [0010](../patches/0010-hdl-path-concat-methods.patch) adds the
constructor and the two methods. `set_slices` and `get_slices` copy the array
in and out. `set`, `add_slice`, `add_path` and the public array are
unchanged, so existing code works as before. The standard gives no method that
returns the name, so the constructor keeps it in a local variable. Without the
macro the official code is compiled and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

On the full suite, the compatible-mode build of 0001 to 0010 matched the
official release in verdicts, reasons and the whole output. In the fix mode
12 of the 13 tests of the task matched, and no test outside the two API tasks
changed ([details](seq-api.md#full-suite)).

The thirteenth,
[`test_reg_hdl_full_ancestor_defaults_standard_view79`](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/tests/u18/test_reg_hdl_full_ancestor_defaults_standard_view79.sv),
now compiles and prints the same line as its control that reads the public
array, which also differs from the expectation on the official release and is
in the interpretation group READ I032. When the kind is omitted, the official
`uvm_reg::get_full_hdl_path` takes the default kind of the register's parent
and passes it to every ancestor. The test expects each ancestor block to use
its own default kind. [HDL-ANCESTORS](hdl-ancestors.md) fixed this later.

[`hdl_api_controls.sv`](hdl_api_controls.sv) uses the constructor with a name,
`set_slices` and `get_slices` when it is built without a define, and the
constructor without arguments and the public array when it is built with
`-DHDL_API_MEMBERS`. On kirimasim the official release, the compatible-mode
build and the fix-mode build through the array, and the fix-mode build through
the methods, printed the same lines:

| Step | Result |
|---|---|
| Construct | No slices |
| Set two slices, and the same two on a second path | The two slices in the order given |
| Change the input array and the returned array afterwards | The stored slices are unchanged |
| `add_slice` after setting | Three slices; the second path keeps two |
| Set one slice | Only that slice; the second path keeps two |
| Set an empty array, then `add_path` | Only the added path |
| `uvm_reg::add_hdl_path` with two slices, then `get_hdl_path` | One path with the two slices |

When `set_slices` appended to the array instead of replacing it, or did
nothing, the fix-mode build printed different lines in the fifth and sixth
steps, or from the second step on.

Verilator 5.054 built the controls with the official release through the
array and with the fix-mode build through the methods. Both printed the same
lines as kirimasim.

## Limits

- The name given to the constructor cannot be read back, because the
  standard gives no method for it.
- A derived class that already declares `set_slices` or `get_slices` with
  another signature no longer compiles in the fix mode.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "p10$mode" \
    patches/000[1-9]-*.patch patches/0010-*.patch
done
for run in 2020.3.2:-DHDL_API_MEMBERS 2020.3.2-p10compat:-DHDL_API_MEMBERS \
    2020.3.2-p10fix:-DHDL_API_MEMBERS 2020.3.2-p10fix:-DNONE; do
  src="$SUITE/third_party/uvm/${run%%:*}/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=hdl_api_controls "+incdir+$src" -DUVM_NO_DPI \
    "${run#*:}" "$src/uvm_pkg.sv" checks/hdl_api_controls.sv | grep '^UT:'
done
```

The full-suite commands for patches 0001 to 0010 are in [SEQ-API](seq-api.md#full-suite).
