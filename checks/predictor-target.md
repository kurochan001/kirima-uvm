# M3 RAL PREDICTOR-TARGET — the register that pre_predict selects

[日本語](predictor-target.ja.md) · [Patch 0088](../patches/0088-predictor-target.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 19.3.3.2 says that `pre_predict` of `uvm_reg_predictor` can be
overridden to change the value or redirect the target register. UVM 2020.3.2
uses a changed value, but samples and predicts the register at the observed
address even when `pre_predict` sets another register as the element of the item
(group L137).

In the fix mode, [0088](../patches/0088-predictor-target.patch) samples and
predicts the register that the item names after `pre_predict`. Without the macro
the official code is compiled and each line keeps its number.

## Results on 25 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The test of the group fails with the official release and the compatible-mode
build, and matched its expected output with `KIRIMA_UVM_FIX_ALL` or
`KIRIMA_UVM_FIX_PREDICTOR_TARGET`.

In [`ral_backdoor_controls.sv`](ral_backdoor_controls.sv), described in
[BACKDOOR-INHERIT](backdoor-inherit.md), the predictor observes transactions at
the address of register `from`, which starts at `55`, and `pre_predict` may name
register `to`, which starts at `66`. The official release and the
compatible-mode build printed the same lines:

| Observed at `from` | Official release: `from`, `to` | Fix mode: `from`, `to` |
|---|---|---|
| Write `11` | `11`, `66` | the same |
| Write `12`, changed to `77` | `77`, `66` | the same |
| Write `13`, redirected to `to` | `13`, `66`, `from` sampled | `77`, `13`, `to` sampled |
| Read `14`, redirected to `to` | `14`, `66`, `from` sampled | `77`, `14`, `to` sampled |
| Write `15`, a field of `to` as the element | `15`, `66` | `15`, `14` |
| Write `16`, no redirection | `16`, `66` | `16`, `14` |

The compatible-mode build serves as the reverted change. In mutations of the
fix, sampling the observed register changed two lines, and predicting the
observed register changed four. Verilator 5.054 printed the same lines as
kirimasim for the official release and the fix-mode build.

### Full suite

On the full suite, with four workers, the default seed, `UVM_NO_DPI` and 900
seconds per test, the compatible-mode build of 0001 to 0088 gave the same
verdicts and reasons as the official release on all 2,829 tests, and the same
whole output on all 2,517 tests that print output. Compared with the fix-mode
build of 0001 to 0079 from
[HDL-DEFAULT-INHERIT](hdl-default-inherit.md#full-suite), the fix-mode build of
0001 to 0088 changed 17 tests and nothing else, and all 17 now match: the four
each of [REG-HOOK-ORDER](reg-hook-order.md) and
[BACKDOOR-CODEC](backdoor-codec.md), the three of [HOOK-MAP](hook-map.md), and
the one each of [MEM-POST-WRITE-ORDER](mem-post-write-order.md),
[MEM-SAMPLE-COUNT](mem-sample-count.md),
[BACKDOOR-INHERIT](backdoor-inherit.md),
[BACKDOOR-READ-PREDICT](backdoor-read-predict.md),
[VREG-FIELD-POST-ORDER](vreg-field-post-order.md) and PREDICTOR-TARGET. The
build had 2,556 matches, 125 failures and 148 unsupported.

## Limits

- The block samples the observed address, and the messages of the predictor name
  the register at that address, as before.
- A check on read compares the value with the mirror of the register at the
  observed address, before `pre_predict` runs.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM` to
an absolute path. Start in the repository root. These builds serve the pages
from [REG-HOOK-ORDER](reg-hook-order.md) to PREDICTOR-TARGET.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "y88$mode" \
    patches/000[1-9]-*.patch patches/00[1-7][0-9]-*.patch patches/008[0-8]-*.patch
done
for top in ral_hook_controls ral_backdoor_controls; do
  for lib in 2020.3.2 2020.3.2-y88compat 2020.3.2-y88fix; do
    src="$SUITE/third_party/uvm/$lib/src"
    "$KIRIMASIM" --timescale=1ns/1ps --top="$top" "+incdir+$src" -DUVM_NO_DPI \
      "$src/uvm_pkg.sv" "checks/$top.sv" | grep '^UT:'
  done
done
```

For the full suite, `$SUITE/out/a.json` and `$SUITE/out/cap-a` are the official
run and capture from the [setup](../docs/failures.md#reproduction) and
[the C0 checks](compat.md#reproduction), and `$SUITE/out/x79fix.json` the
fix-mode run of 0001 to 0079 from
[HDL-DEFAULT-INHERIT](hdl-default-inherit.md#reproduction). The runners exit 1
because failures remain. The comparisons should exit 0.

```sh
cd "$SUITE"
for mode in compat fix; do
  python3 tools/run_with_uvm.py --lock "out/2020.3.2-y88$mode.lock" \
    tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json "out/y88$mode.json"
done
cd "$KIRIMA_UVM"
python3 tools/full_output_uvm.py capture "$SUITE" --lock "$SUITE/out/2020.3.2-y88compat.lock" -- \
  --simulator kirimasim --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-y88compat" -j 4
python3 tools/full_output_uvm.py compare --expect-count 2729 "$SUITE/out/cap-a" "$SUITE/out/cap-y88compat"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/a.json" "$SUITE/out/y88compat.json"
expect=()
for id in $(awk -F, '$1 == "RAL" && $2 ~ /^L(048|049|050|058|059|111|118|119|120|133|137|142)$/ {print $3}' docs/failures.csv); do
  expect+=(--expect-fix "$id")
done
python3 tools/compare_runs.py --expect-count 2829 "${expect[@]}" \
  "$SUITE/out/x79fix.json" "$SUITE/out/y88fix.json"
```
