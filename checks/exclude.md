# M2 EXCLUDE — block exclusion in the combined access sequence

[日本語](exclude.ja.md) · [Patch 0006](../patches/0006-access-seq-block-exclusion.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 E.3.3 describes `uvm_reg_mem_access_seq`, which runs
`uvm_reg_access_seq` (E.3.2) on the registers and `uvm_mem_access_seq` (E.5.2)
on the memories of a block. It does not verify blocks and registers with the
`NO_REG_TESTS` or `NO_REG_ACCESS_TEST` attribute.

UVM 2020.3.2 checks `NO_REG_ACCESS_TEST` only before the register part. The
memory part still runs on a block with that attribute unless the block also
has `NO_MEM_ACCESS_TEST`, and `uvm_mem_access_seq` enters child blocks with
`NO_REG_ACCESS_TEST` as well.

In the fix mode, [0006](../patches/0006-access-seq-block-exclusion.patch)
changes only `uvm_reg_mem_access_seq`. The memory part, including its call of
the `reset_blk` hook, is skipped when the block has `NO_REG_ACCESS_TEST`. The
memory part runs a subclass of `uvm_mem_access_seq` that also skips child
blocks with that attribute. The subclass registers no type of its own, so the
sequence still reports the type name `uvm_mem_access_seq`. `uvm_mem_access_seq`
used on its own is unchanged, because E.5.2 does not name `NO_REG_ACCESS_TEST`.
Without the macro the official code is compiled and each line keeps its
number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The [pinned test](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/tests/uE/test_combined_access_wrapper_honors_block_exclusion_with_direct_controls.sv)
sets `NO_REG_ACCESS_TEST` on a block, runs the combined sequence and then
checks a register and a memory directly. On the official release the
combined sequence accessed the memories (`skipped 0`). With
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_EXCLUDE` it accessed nothing and the
output matched the expectation. Of the 39 suite tests that use the access or
built-in sequences, the compatible-mode build printed the same `UT:` lines as
the official release for all 39. The fix-mode build changed only this test
and the direct construction test of [VIRTUAL](virtual.md).

[`exclude_controls.sv`](exclude_controls.sv) builds a block with a register
`r0` and a memory `m0` and a child block `sub` with `r1` and `m1`, and runs
the combined sequence once per case.

| Attribute | Official, and compatible mode | Fix mode |
|---|---|---|
| None | `m0 m1 r0 r1`, `reset_blk` twice | Same |
| `NO_REG_ACCESS_TEST` on the block | `m0 m1`, `reset_blk` once | Nothing, `reset_blk` not called |
| `NO_REG_ACCESS_TEST` on `sub` | `m0 m1 r0` | `m0 r0` |
| `NO_MEM_ACCESS_TEST` on the block | `r0 r1` | Same |
| `NO_REG_TESTS` on `sub` | `m0 r0` | Same |

No case reported a warning or an error other than the frontdoor lock warning
that the library gives for every user frontdoor. A fix-mode build without the
check before the memory part still called `reset_blk` once in the second
case, and one without the subclass accessed `m1` in the third. Verilator
5.054 built the controls with the official release and the fix-mode build
and printed the same `UT:` lines as kirimasim for each.

On the full suite, the builds of 0001 to 0007 were compared with the
official release and with the fix-mode build of 0001 to 0003
([details](map.md#full-suite)). The compatible-mode build matched the official
release in verdicts, reasons and the whole output. In the fix mode 0006
changed only the target test, which now matches.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "e6$mode" \
    patches/0001-field-op-flags.patch patches/0002-field-write-mask.patch \
    patches/0003-run-test-abort-order.patch patches/0004-reg-fifo-construction.patch \
    patches/0005-built-in-seq-virtual.patch patches/0006-access-seq-block-exclusion.patch
done
for lib in 2020.3.2 2020.3.2-e6compat 2020.3.2-e6fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=exclude_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/exclude_controls.sv | grep '^UT:'
done
```

The full-suite commands for patches 0001 to 0007 are in [MAP](map.md#reproduction).
