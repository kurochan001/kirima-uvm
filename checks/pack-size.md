# M3 RECORD PACK-SIZE — the size limits of pack_field and pack_field_int

[日本語](pack-size.ja.md) · [Patch 0025](../patches/0025-packer-field-size-limit.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 16.5.4.8 and 16.5.4.9 say that `uvm_packer::pack_field`
generates an error message when the size is larger than
`` `UVM_MAX_STREAMBITS ``, and `pack_field_int` when it is larger than 64.
UVM 2020.3.2 packs the bits without a message, taking zeros for the bits
beyond the value (groups L044 and L101).

In the fix mode, [0025](../patches/0025-packer-field-size-limit.patch) makes
the two methods report the error `UVM/BASE/PACKER/BAD_SIZE`, the ID that
`pack_bits` uses for a bad size, and pack nothing, as `pack_bits` does. The
message names no file and line, so that every message of the library keeps
its line. Sizes within the limits are unchanged. Without the macro the
official code is compiled and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The three tests of the groups fail with the official release and the
compatible-mode build, where no error is reported, and matched their
expected output with `KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_PACK_SIZE`.
Apart from the tests of [UNPACK-ENUM](unpack-enum.md),
[COPIER-NAME](copier-name.md) and [PACK-PAIR](pack-pair.md), the other 71
suite tests that pack or unpack gave the same results with the builds of
0001 to 0025 in both modes.

[`pack_size_controls.sv`](pack_size_controls.sv) packs a value with
`pack_field_int` at sizes 64, 65 and 128 and with `pack_field` at sizes 4096
and 4097, then packs `8'h5a`, and prints the errors, the packed size and the
byte unpacked after the value. The official release has no setting that
reports the error, so the controls have no define: only the lines with a
size above the limit should differ.

| Call | Official release and compatible mode | Fix mode |
|---|---|---|
| `pack_field_int`, 64 bits | No error, 72 bits | The same |
| `pack_field_int`, 65 or 128 bits | No error, 73 or 136 bits | One error, 8 bits |
| `pack_field`, 4096 bits | No error, 4104 bits | The same |
| `pack_field`, 4097 bits | No error, 4105 bits | One error, 8 bits |

Every step unpacked `5a` after the value. The fix-mode errors read, for
example, `pack_field_int called with size '65', which exceeds the maximum of
'64'`. Each of two mutations changed the output: an error from the limit
itself on reported the two sizes at the limit, and packing after the error
kept the official sizes.

Verilator 5.054 printed the same lines as kirimasim for the official
release and for the fix-mode build.

### Full suite

On the full suite, with four workers, the default seed, `UVM_NO_DPI` and 900
seconds per test, the compatible-mode build of 0001 to 0025 gave the same
verdicts and reasons as the official release on all 2,829 tests, and the same
whole output on all 2,517 tests that print output. Compared with the fix-mode
build of 0001 to 0020 from [COPIER-NAME](copier-name.md#full-suite), the
fix-mode build of 0001 to 0025 changed seven tests and nothing else: the
tests of [CB-DELETE](cb-delete.md), [SHOW-MAX](show-max.md),
[MAX-DEPTH](max-depth.md), [PACK-PAIR](pack-pair.md) and the three of
PACK-SIZE now match. It had 2,419 matches, 262 failures and 148
unsupported.

## Limits

- The unpacking methods keep the official behavior, since the standard
  states no limit for them.
- The error names no file and line, unlike the other messages of the
  packer.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "i25$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-5]-*.patch
done
for lib in 2020.3.2 2020.3.2-i25compat 2020.3.2-i25fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=pack_size_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/pack_size_controls.sv | grep '^UT:'
done
```

For the full suite, `$SUITE/out/a.json` and `$SUITE/out/cap-a` are the
official run and capture from the [setup](../docs/failures.md#reproduction) and
[the C0 checks](compat.md#reproduction), and `$SUITE/out/c20fix.json` the
fix-mode run of 0001 to 0020 from [COPIER-NAME](copier-name.md#reproduction).
The runners exit 1 because failures remain. The comparisons should exit 0.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "f25$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-5]-*.patch
done
cd "$SUITE"
for mode in compat fix; do
  python3 tools/run_with_uvm.py --lock "out/2020.3.2-f25$mode.lock" \
    tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json "out/f25$mode.json"
done
cd "$KIRIMA_UVM"
python3 tools/full_output_uvm.py capture "$SUITE" --lock "$SUITE/out/2020.3.2-f25compat.lock" -- \
  --simulator kirimasim --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-f25compat" -j 4
python3 tools/full_output_uvm.py compare --expect-count 2729 "$SUITE/out/cap-a" "$SUITE/out/cap-f25compat"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/a.json" "$SUITE/out/f25compat.json"
expect=()
for id in $(awk -F, '$1 == "RECORD" && $2 ~ /^L(143|098|103|144|044|101)$/ {print $3}' docs/failures.csv); do
  expect+=(--expect-fix "$id")
done
python3 tools/compare_runs.py --expect-count 2829 "${expect[@]}" \
  "$SUITE/out/c20fix.json" "$SUITE/out/f25fix.json"
```
