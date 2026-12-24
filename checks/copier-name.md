# M3 RECORD COPIER-NAME — an unnamed copier by default

[日本語](copier-name.ja.md) · [Patch 0020](../patches/0020-copier-default-name.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 16.6.2.1 declares `new(string name = "")` for `uvm_copier`,
so a copier constructed without a name is unnamed. UVM 2020.3.2 names it
`uvm_copier` (group L102).

In the fix mode, [0020](../patches/0020-copier-default-name.patch) makes the
default `""`. The default copier of the core service passes its own name,
`uvm_default_copier`, and is unaffected. Without the macro the official code
is compiled and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The test of the group fails with the official release and the
compatible-mode build, where the copier is named `uvm_copier`, and matched
its expected output with `KIRIMA_UVM_FIX_ALL` or
`KIRIMA_UVM_FIX_COPIER_NAME`. Of the other 39 suite tests that name
`uvm_copier`, 5 ACTIVE-POLICY tests differ between the modes because of
[0011](active-policy.md); the rest gave the same results in both modes.

[`copier_name_controls.sv`](copier_name_controls.sv) constructs a copier
without a name, copies an object with it and prints the names of that
copier and of the default copier. Built with `-DCOPIER_NAME_OFFICIAL` it
passes `""` as the name. The official release and the compatible-mode build
with the define, and the fix-mode build both ways, printed the same lines:
an empty name, the copied value 5 and `uvm_default_copier`. The official
release without the define prints `uvm_copier` as the first name.

A mutation that made the default `"copier"` changed the first name.

Verilator 5.054 printed the same lines as kirimasim: an empty first name for
the official release with the define and for the fix-mode build without it,
and `uvm_copier` for the official release without the define.

### Full suite

On the full suite, with four workers, the default seed, `UVM_NO_DPI` and 900
seconds per test, the compatible-mode build of 0001 to 0020 gave the same
verdicts and reasons as the official release on all 2,829 tests, and the same
whole output on all 2,517 tests that print output. Compared with the fix-mode
build of 0001 to 0017 from [PREDICTOR-NAME](predictor-name.md#full-suite), the
fix-mode build of 0001 to 0020 changed three tests and nothing else: the
tests of [ROOT-NAME](root-name.md), [RADIX-ENABLED](radix-enabled.md) and
COPIER-NAME now match. It had 2,412 matches, 269 failures and 148
unsupported.

## Limits

- Code that relied on the name `uvm_copier` of a copier constructed without
  a name, for example in messages, prints an empty name in the fix mode.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "c20$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/0020-*.patch
done
for run in 2020.3.2:-DCOPIER_NAME_OFFICIAL 2020.3.2-c20compat:-DCOPIER_NAME_OFFICIAL \
    2020.3.2-c20fix:-DCOPIER_NAME_OFFICIAL 2020.3.2-c20fix:-DNONE; do
  src="$SUITE/third_party/uvm/${run%%:*}/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=copier_name_controls "+incdir+$src" -DUVM_NO_DPI \
    "${run#*:}" "$src/uvm_pkg.sv" checks/copier_name_controls.sv | grep '^UT:'
done
```

For the full suite, `$SUITE/out/a.json` and `$SUITE/out/cap-a` are the
official run and capture from the [setup](../docs/failures.md#reproduction) and
[the C0 checks](compat.md#reproduction), and `$SUITE/out/z17fix.json` the
fix-mode run of 0001 to 0017 from [PREDICTOR-NAME](predictor-name.md#reproduction).
The runners exit 1 because failures remain. The comparisons should exit 0.

```sh
cd "$SUITE"
for mode in compat fix; do
  python3 tools/run_with_uvm.py --lock "out/2020.3.2-c20$mode.lock" \
    tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json "out/c20$mode.json"
done
cd "$KIRIMA_UVM"
python3 tools/full_output_uvm.py capture "$SUITE" --lock "$SUITE/out/2020.3.2-c20compat.lock" -- \
  --simulator kirimasim --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-c20compat" -j 4
python3 tools/full_output_uvm.py compare --expect-count 2729 "$SUITE/out/cap-a" "$SUITE/out/cap-c20compat"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/a.json" "$SUITE/out/c20compat.json"
expect=()
for id in $(awk -F, '$1 == "RECORD" && $2 ~ /^L(106|104|102)$/ {print $3}' docs/failures.csv); do
  expect+=(--expect-fix "$id")
done
python3 tools/compare_runs.py --expect-count 2829 "${expect[@]}" \
  "$SUITE/out/z17fix.json" "$SUITE/out/c20fix.json"
```
