# M3 CORE FIELD-OP — uvm_field_op before set and after flush

[日本語](field-op.ja.md) · [Patch 0030](../patches/0030-field-op-state-checks.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 5.7.2.3 says that `uvm_field_op::get_op_name` shall
generate an error if `set` was never called, or `flush` was called more
recently than `set`. UVM 2020.3.2 returns the name of the last operation
type without a message, and `flush` keeps that type (group L025, two
tests). 5.7.2.7 says that `user_hook_enabled` returns the user hook bit,
which defaults to 1 and is cleared only by `disable_user_hook`. UVM
2020.3.2 reports `UVM/FIELD_OP/GET_USER_HOOK` as an error and returns 0
before `set` and after `flush` (group L026, two tests).

In the fix mode, [0030](../patches/0030-field-op-state-checks.patch) makes
`get_op_name` report `UVM/FIELD_OP/GET_OP_NAME` as an error and return an
empty name when the operation is not set, like the errors of `get_op_type`,
`get_policy` and `get_rhs`. `user_hook_enabled` returns the bit without a
message. The library calls `user_hook_enabled` only after `set`. Without the
macro the official code is compiled and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The four tests of the groups fail with the official release and the
compatible-mode build and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_FIELD_OP`. The other 38 suite tests
that use `uvm_field_op` or `do_execute_op` gave the same results with the
builds of 0001 to 0030 in both modes.

[`field_op_controls.sv`](field_op_controls.sv) asks a `uvm_field_op` for its
name and user hook bit before `set`, after `set(UVM_PRINT)`, after
`disable_user_hook`, after `flush` and after `set(UVM_COPY)`. A catcher
turns each error into a line with its id. The official release cannot
emulate the fix, so the controls have no define. The official release and
the compatible-mode build printed the same lines. The fix-mode build
differed only before `set` and after `flush`:

| State | Official release | Fix mode |
|---|---|---|
| Before `set` | `GET_USER_HOOK` error, name `''`, hook 0 | `GET_OP_NAME` error, name `''`, hook 1 |
| After `set(UVM_PRINT)` | name `print`, hook 1 | the same |
| After `disable_user_hook` | name `print`, hook 0 | the same |
| After `flush` | `GET_USER_HOOK` error, name `print`, hook 0 | `GET_OP_NAME` error, name `''`, hook 1 |
| After `set(UVM_COPY)` | name `copy`, hook 1 | the same |

Each of two mutations changed the output: keeping the official condition of
`user_hook_enabled` brought back its errors and the hook bit 0, and
reporting the error without returning an empty name returned `print` after
`flush`.

Verilator 5.054 printed the same lines as kirimasim for the official release
and the fix-mode build.

The full-suite results for 0001 to 0033 are in
[HEARTBEAT](heartbeat.md#full-suite).

## Limits

- Code that calls `get_op_name` on an operation that is not set gets an
  error in the fix mode, and an empty name where the official release
  returned the name of the last operation.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "o30$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/0030-*.patch
done
for lib in 2020.3.2 2020.3.2-o30compat 2020.3.2-o30fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=field_op_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/field_op_controls.sv | grep '^UT:'
done
```

The full-suite commands for 0001 to 0033 are in
[HEARTBEAT](heartbeat.md#reproduction).
