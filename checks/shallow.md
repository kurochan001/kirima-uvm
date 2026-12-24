# M3 RECORD SHALLOW — the shallow recursion policy

[日本語](shallow.ja.md) · [Patch 0027](../patches/0027-policy-shallow-recursion.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 F.2.1.6 says that with `UVM_SHALLOW` an operation does not
enter the object fields of the target object and treats them as references.
16.2.5.9, 16.3.4.1, 16.4.2.1 and 16.6.3 say the same for printing,
comparing, recording and copying. UVM 2020.3.2 checks only for
`UVM_REFERENCE` in these four policies, so `UVM_SHALLOW` recurses like
`UVM_DEEP`. A shallow print enters the children (group L105), a shallow
compare of two objects whose children are equal but distinct passes (L096),
and a shallow copy gives the target new children (L099).

In the fix mode, [0027](../patches/0027-policy-shallow-recursion.patch)
keeps, beside the stack of active objects of each policy, whether the
recursion policy was `UVM_SHALLOW` when each object was entered. While the
policy is `UVM_SHALLOW` and the active object was entered with it, an object
field is handled as with `UVM_REFERENCE`:

- `print_object` prints it as a reference;
- `compare_object` compares the handles;
- the recorder records its instance id and does not enter it;
- `` `uvm_copy_object `` assigns the handle.

B.2.1 says that the recursion policy in a field macro flag applies to the
field. A flag that names another policy is applied as before: a `UVM_DEEP`
field below a shallow operation is entered deeply, and a `UVM_SHALLOW` field
below a deep operation is entered with its own object fields as references.
A flag equal to the policy in effect changes nothing, as in the official
printing and recording macros, so a `UVM_SHALLOW` field below a shallow
operation is a reference. Without the macro the official code is compiled
and each line keeps its number. The patch goes after
[0011](active-policy.md), [0018](root-name.md), [0019](radix-enabled.md),
[0020](copier-name.md), [0022](show-max.md) and [0023](max-depth.md), which
change the same files.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The three tests of the groups fail with the official release and the
compatible-mode build, where the shallow print visits all three objects, the
shallow compare passes and the shallow copy has its own child. They matched
their expected output with `KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_SHALLOW`.

[`shallow_controls.sv`](shallow_controls.sv) builds a tree whose root has
three object fields with the default flag, `UVM_DEEP` and `UVM_SHALLOW`, each
with a child of its own. It prints, compares, copies and records the tree
with `UVM_DEEP`, `UVM_SHALLOW` and `UVM_DEFAULT_POLICY`. The official release
cannot emulate the fix, so the controls have no define. The official release
and the compatible-mode build printed the same lines. The fix-mode build
differed in each of them as follows. For printing, comparing and recording,
the digits say whether the user hook of the root, child, child.child, deep,
deep.child, flat and flat.child ran. For copying, they say whether the copy
shares child, child.child, deep, deep.child, flat and flat.child with the
source.

| Operation | Policy | Official release | Fix mode |
|---|---|---|---|
| Print | Deep or default | `1111111` | `1111110` |
| Print | Shallow | `1111111` | `1001100` |
| Compare | Deep or default | equal 1, result 0, `1111111` | equal 0, result 1, `1111110` |
| Compare | Shallow | equal 1, result 0, `1111111` | equal 0, result 2, `1001100` |
| Copy | Deep or default | `000000` | `000001` |
| Copy | Shallow | `000000` | `110011` |
| Record | Deep or default | `1111111` | `1111110` |
| Record | Shallow | `1111111` | `1001100` |

The depth of active objects was 0 after each operation. Each of three
mutations changed the output. Recording no shallow entries brought back the
official results. Copying a `UVM_SHALLOW` field below a shallow copy instead
of sharing it gave `110001`. Checking the recorded object itself instead of
its parent recorded nothing with the shallow policy and left out flat with
the others.

Verilator 5.054 printed the same lines as kirimasim for the official release
and the fix-mode build.

The full-suite results for 0001 to 0028 are in
[LINK-FREED](link-freed.md#full-suite).

## Limits

- A field declared with `UVM_SHALLOW` is now copied, compared, printed and
  recorded shallowly in the fix mode, where the official release treats it
  as deep. Code that relied on a deep copy of such a field shares its object
  fields.
- `uvm_copier::copy_object` called directly from `do_copy` still copies the
  object, because it cannot assign the caller's handle. The field macros and
  `` `uvm_copy_object `` share the handle.
- The library's `flush` methods do not reach `uvm_policy::flush`, except the
  packer's, whose entries are never shallow. The patch clears the entries
  there to keep them beside the active objects.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "k27$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-7]-*.patch
done
for lib in 2020.3.2 2020.3.2-k27compat 2020.3.2-k27fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=shallow_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/shallow_controls.sv | grep '^UT:'
done
```

The full-suite commands for 0001 to 0028 are in
[LINK-FREED](link-freed.md#reproduction).
