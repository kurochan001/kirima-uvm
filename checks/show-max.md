# M3 RECORD SHOW-MAX — a miscompare message limit of zero

[日本語](show-max.ja.md) · [Patch 0022](../patches/0022-comparer-zero-message-limit.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 16.3.5.1 makes `show_max` the maximum number of miscompare
messages of a comparison, and 16.3.3.7 says that `print_msg` prints a
message only when the message count is less than the limit. A limit of 0
therefore prints no message. UVM 2020.3.2 treats 0 as no limit and prints every
message (group L098).

In the fix mode, [0022](../patches/0022-comparer-zero-message-limit.patch)
prints no miscompare message of the fields when the limit is 0. The summary
at the end of the comparison then reports `(0 shown)`, as it reports the
count shown for any other limit that was reached. Results, `get_miscompares`
and limits above 0 are unchanged. Without the macro the official code is
compiled and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The test of the group fails with the official release and the
compatible-mode build, where the comparer still reports the three
miscompares with a limit of 0, and matched its expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_SHOW_MAX`. Apart from the test of
[COPIER-NAME](copier-name.md), the other 82 suite tests that compare
objects gave the same results with the builds of 0001 to 0022 in both modes,
including the 11 other tests that set the limit to 0.

[`show_max_controls.sv`](show_max_controls.sv) compares two objects that
differ in three fields with limits 0, 1, 2 and 5, and prints the number of
miscompare messages of the fields and the summary. The official release has
no setting that prints no message, so the controls have no define: only the
line for limit 0 should differ.

| Limit | Official release and compatible mode | Fix mode |
|---|---|---|
| 0 | 3 messages, `3 Miscompare(s) for object x` | 0 messages, `3 Miscompare(s) (0 shown) for object x` |
| 1 | 1 message, `3 Miscompare(s) (1 shown) for object x` | The same |
| 2 | 2 messages, `3 Miscompare(s) (2 shown) for object x` | The same |
| 5 | 3 messages, `3 Miscompare(s) for object x` | The same |

Every comparison had the result 3. Each of two mutations changed the line
for limit 0: keeping the official test of the field messages printed three
messages, and keeping the official test of the summary left out
`(0 shown)`.

Verilator 5.054 printed the same lines as kirimasim for the official
release and for the fix-mode build.

The full-suite results for 0001 to 0025 are in
[PACK-SIZE](pack-size.md#full-suite).

## Limits

- Code that set the limit to 0 to see every miscompare message sees none in
  the fix mode. A large limit keeps them all in both modes.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "e22$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-2]-*.patch
done
for lib in 2020.3.2 2020.3.2-e22compat 2020.3.2-e22fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=show_max_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/show_max_controls.sv | grep '^UT:'
done
```

The full-suite commands for 0001 to 0025 are in
[PACK-SIZE](pack-size.md#reproduction).
