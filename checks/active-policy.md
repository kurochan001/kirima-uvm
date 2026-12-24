# M3 BUILD L008 — the active policies of an object

[日本語](active-policy.ja.md) · [Patch 0011](../patches/0011-active-policy-stack.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 5.3.14 gives every `uvm_object` a stack of the policies
operating on it. `push_active_policy` pushes a policy and reports an error
for `null`, `pop_active_policy` pops the top, and `get_active_policy` returns
it; both return `null` when the stack is empty. 16.1.3.1 and 16.1.3.2 add
that a policy pushes itself onto that stack when it pushes the object onto
its own stack of active objects, and pops itself when it pops the object.

UVM 2020.3.2 has neither the three methods nor the stack. The call in
`uvm_policy::push_active_object` is commented out with a reference to
Mantis 6438, so code that calls the methods does not compile.

In the fix mode, [0011](../patches/0011-active-policy-stack.patch) adds the
stack and the three methods to `uvm_object`, and `push_active_object` and
`pop_active_object` push and pop the policy on the object as well. Every
print, comparison, copy, pack, unpack and record therefore also pushes and
pops the policy on the object. The error for `null` is reported from
`src/kirima/fix_active_policy.svh`, so that no line of the official files
gains a message. Without the macro the official code is compiled and each
line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The 5 tests of group L008 fail to compile with the official release and the
compatible-mode build. With `KIRIMA_UVM_FIX_ALL` or
`KIRIMA_UVM_FIX_ACTIVE_POLICY`, all 5 matched their expected output.

[`active_policy_controls.sv`](active_policy_controls.sv) records, in the hooks
of a user object, the object that the policy reports as active, which every
build has. Built without a define, it also records the policy that the object
reports as active, checks the stacks after each operation and calls the
methods directly, which needs the fix mode. Built with
`-DACTIVE_POLICY_OFFICIAL`, it records only the first part. The official
release, the compatible-mode build and the fix-mode build printed the same
lines with the define.

| Step | Fix mode, without the define |
|---|---|
| Print an object with an object field | Both objects see the printer while they are printed |
| Compare the printed object with another inside its `do_print` | The comparer is on top during the comparison, and the printer again after it |
| Compare, pack and unpack | Each object sees the comparer or the packer |
| After each operation | Both stacks are empty |
| Push a printer and a comparer directly | The comparer is on top |
| Push `null` | One error; the comparer stays on top |
| Pop three times | The comparer, the printer, then `null` |

Each of three mutations changed the output: without the push in
`push_active_object` the objects saw `null`; without the pop the stacks were
not empty afterwards; and when `get_active_policy` returned the bottom of the
stack, the comparison inside the print saw the printer.

Verilator 5.054 built the controls with the official release and the define,
and with the fix-mode build without it. Both printed the same lines as
kirimasim.

The full-suite results for 0001 to 0012 are in [DECLS](decls.md#full-suite).

## Limits

- Every operation of a policy on an object now also updates the stack of the
  object, which costs time and memory in the fix mode.
- A derived class that already declares one of the three methods with
  another signature no longer compiles in the fix mode.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "q11$mode" \
    patches/000[1-9]-*.patch patches/001[01]-*.patch
done
for run in 2020.3.2:-DACTIVE_POLICY_OFFICIAL 2020.3.2-q11compat:-DACTIVE_POLICY_OFFICIAL \
    2020.3.2-q11fix:-DACTIVE_POLICY_OFFICIAL 2020.3.2-q11fix:-DNONE; do
  src="$SUITE/third_party/uvm/${run%%:*}/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=active_policy_controls "+incdir+$src" -DUVM_NO_DPI \
    "${run#*:}" "$src/uvm_pkg.sv" checks/active_policy_controls.sv | grep '^UT:'
done
```

The full-suite commands for 0001 to 0012 are in
[DECLS](decls.md#reproduction).
