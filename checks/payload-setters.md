# M3 READ PAYLOAD-SETTERS — the setters of an unpacked payload

[日本語](payload-setters.ja.md) · [Patch 0110](../patches/0110-payload-setters.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 12.3.4.2.5 says that `do_unpack` of `uvm_tlm_generic_payload`
sets the fields through nine setters and lists their order. The setters are
virtual, but `do_unpack` of UVM 2020.3.2 writes the members directly, so an
override does not see the values (group I006).

In the fix mode, [0110](../patches/0110-payload-setters.patch) unpacks the same
bits and passes each value to its setter in the listed order. Without the macro
the official code is compiled and each line keeps its number.

## Results on 25 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The two tests of the group fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_PAYLOAD_SETTERS`.

[`read_base_controls.sv`](read_base_controls.sv) unpacks a payload into an
object that records the calls of the setters. The official release and the
compatible-mode build printed the same lines:

| Target | Official release | Fix mode |
|---|---|---|
| Empty | no setter called | nine setters in the listed order, same values |
| Longer arrays | no setter called, arrays keep their length | nine setters, same values and lengths |
| `set_address` keeps 16 bits | 64-bit address | 16-bit address |

The compatible-mode build serves as the reverted change. A mutation that does
not call the setters changed six lines. Verilator 5.054 printed the same lines
as kirimasim for the official release and for the fix-mode build.

### Full suite

On the full suite, with four workers, the default seed, `UVM_NO_DPI` and 900
seconds per test, the compatible-mode build of 0001 to 0110 gave the same
verdicts and reasons as the official release on all 2,829 tests, and the same
whole output on all 2,517 tests that print output. Compared with the fix-mode
build of 0001 to 0100 from [CORE-SERVICE-BASE](core-service-base.md#full-suite),
the fix-mode build of 0001 to 0110 changed 17 tests and nothing else, and all 17
now match: the three each of [MEM-MAP-ACCESS](mem-map-access.md) and
[TEST-SEQ-SKIPS](test-seq-skips.md), the two each of
[PRINTED-NAMES](printed-names.md), [HDL-ANCESTORS](hdl-ancestors.md) and
PAYLOAD-SETTERS, and the one each of [RECORD-COUNTS](record-counts.md),
[EVENT-CB-MODE](event-cb-mode.md), [REGION-END](region-end.md),
[PREDICTOR-STATUS](predictor-status.md) and [RELEVANT-LIMIT](relevant-limit.md).
The build had 2,605 matches, 76 failures and 148 unsupported.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM` to
an absolute path. Start in the repository root. These builds serve the pages
from [RECORD-COUNTS](record-counts.md) to PAYLOAD-SETTERS. The official release
and the compatible-mode build reject `printed_names_controls.sv`, so the loop
prints nothing for them.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "k110$mode" \
    patches/000[1-9]-*.patch patches/00[1-9][0-9]-*.patch patches/010[0-9]-*.patch \
    patches/0110-*.patch
done
for top in read_base_controls read_reg_controls printed_names_controls; do
  for lib in 2020.3.2 2020.3.2-k110compat 2020.3.2-k110fix; do
    src="$SUITE/third_party/uvm/$lib/src"
    "$KIRIMASIM" --timescale=1ns/1ps --top="$top" "+incdir+$src" -DUVM_NO_DPI \
      "$src/uvm_pkg.sv" "checks/$top.sv" | grep '^UT:'
  done
done
```

For the full suite, `$SUITE/out/a.json` and `$SUITE/out/cap-a` are the official
run and capture from the [setup](../docs/failures.md#reproduction) and
[the C0 checks](compat.md#reproduction), and `$SUITE/out/f100fix.json` the
fix-mode run of 0001 to 0100 from
[CORE-SERVICE-BASE](core-service-base.md#reproduction). The runners exit 1
because failures remain. The comparisons should exit 0.

```sh
cd "$SUITE"
for mode in compat fix; do
  python3 tools/run_with_uvm.py --lock "out/2020.3.2-k110$mode.lock" \
    tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json "out/k110$mode.json"
done
cd "$KIRIMA_UVM"
python3 tools/full_output_uvm.py capture "$SUITE" --lock "$SUITE/out/2020.3.2-k110compat.lock" -- \
  --simulator kirimasim --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-k110compat" -j 4
python3 tools/full_output_uvm.py compare --expect-count 2729 "$SUITE/out/cap-a" "$SUITE/out/cap-k110compat"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/a.json" "$SUITE/out/k110compat.json"
expect=(--expect-fix u18/test_reg_hdl_full_ancestor_defaults_standard_view79)
for id in $(awk -F, '$1 $2 ~ /^(TEXT(I017|I023|I042|I045)|READ(I006|I008|I020|I025|I029|I030|I032|I035|I043|I044))$/ {print $3}' docs/failures.csv); do
  expect+=(--expect-fix "$id")
done
python3 tools/compare_runs.py --expect-count 2829 "${expect[@]}" \
  "$SUITE/out/f100fix.json" "$SUITE/out/k110fix.json"
```
