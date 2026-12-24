# M3 RAL HDL-DEFAULT-INHERIT — the default abstraction of blocks and files

[日本語](hdl-default-inherit.ja.md) · [Patch 0079](../patches/0079-hdl-default-inherit.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 18.1.6.9 says that `uvm_reg_block::get_default_hdl_path`
returns the default design abstraction of the nearest block ancestor when none
was specified for the block, and `"RTL"` when none was specified at all.
18.3.4.6 says the same of `uvm_reg_file` and its nearest register file or block
ancestor. The official getters already ask the parent when the default is empty,
but the default starts as `"RTL"`, so a block or a register file never inherits
the default of its ancestors (groups L046 and L051).

In the fix mode, [0079](../patches/0079-hdl-default-inherit.patch) makes the
default of a block and of a register file start empty, so the getters ask the
ancestors. The getter of a block returns `"RTL"` when neither the block nor any
ancestor has a default, and a register file without a parent also returns
`"RTL"`. `set_default_hdl_path` is unchanged. Without the macro the official
code is compiled and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The four tests of the two groups fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_HDL_DEFAULT_INHERIT`.

In [`ral_query_controls.sv`](ral_query_controls.sv), described in
[MEM-LOCATION-OFFSET](mem-location-offset.md), the root block has the sub-blocks
`kid` and `peer`, `kid` has the sub-block `grand` and the register file `outer`,
and `outer` holds the register file `inner`. Each row prints the defaults of the
root, `kid`, `peer`, `grand`, `outer` and `inner`. The official release and the
compatible-mode build printed the same lines:

| Step | Official release | Fix mode |
|---|---|---|
| No default set | `RTL` for all six | the same |
| The root sets `GATE` | `GATE RTL RTL RTL RTL RTL` | `GATE` for all six |
| `kid` sets `TLM`, then the root `CPU` | `CPU TLM RTL RTL RTL RTL` | `CPU TLM CPU TLM TLM TLM` |
| `outer` sets `NET` | `CPU TLM RTL RTL NET RTL` | `CPU TLM CPU TLM NET NET` |

A register file without a parent gave `RTL` in both builds, and no case reported
a message. The compatible-mode build serves as the reverted change. A mutation
without the `"RTL"` result of the root gave empty defaults in the first row.
Verilator 5.054 printed the same lines as kirimasim for the official release and
the fix-mode build.

### Full suite

On the full suite, with four workers, the default seed, `UVM_NO_DPI` and 900
seconds per test, the compatible-mode build of 0001 to 0079 gave the same
verdicts and reasons as the official release on all 2,829 tests, and the same
whole output on all 2,517 tests that print output. Compared with the fix-mode
build of 0001 to 0067 from [TRY-NEXT-RESET](try-next-reset.md#full-suite), the
fix-mode build of 0001 to 0079 changed 32 tests and nothing else, and all 32 now
match: the five of [MEM-LOCATION-OFFSET](mem-location-offset.md), the four each
of [REG-FIELD-BY-NAME](reg-field-by-name.md) and
[COVERAGE-PREVIOUS](coverage-previous.md), the two each of
[RIGHTS-UNMAPPED](rights-unmapped.md), [MEM-SEQ-NAMES](mem-seq-names.md) and
[VREG-N-BYTES](vreg-n-bytes.md), the three each of
[TLM-BUS2REG-BYTES](tlm-bus2reg-bytes.md) and [VREG-REGION](vreg-region.md), the
one each of [MEM-WALK-EXCLUDE](mem-walk-exclude.md),
[REG-ITEM-INDEX](reg-item-index.md) and
[BLOCK-MAP-BY-NAME](block-map-by-name.md), and the four of HDL-DEFAULT-INHERIT.
The build had 2,539 matches, 142 failures and 148 unsupported.

## Limits

- `set_default_hdl_path` with an empty kind is unchanged. A block copies the
  default that its parent has at that time, so a later change of the parent does
  not reach it, and a register file in a block reports that it has no parent. A
  small check showed both in both builds; no test of the suite covers them.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM` to
an absolute path. Start in the repository root. These builds serve the pages
from [MEM-LOCATION-OFFSET](mem-location-offset.md) to HDL-DEFAULT-INHERIT.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "x79$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-9]-*.patch patches/004[0-9]-*.patch patches/005[0-9]-*.patch \
    patches/006[0-9]-*.patch patches/007[0-9]-*.patch
done
for top in ral_query_controls ral_vreg_controls ral_item_controls ral_mem_seq_controls; do
  for lib in 2020.3.2 2020.3.2-x79compat 2020.3.2-x79fix; do
    src="$SUITE/third_party/uvm/$lib/src"
    "$KIRIMASIM" --timescale=1ns/1ps --top="$top" "+incdir+$src" -DUVM_NO_DPI \
      "$src/uvm_pkg.sv" "checks/$top.sv" | grep '^UT:'
  done
done
```

For the full suite, `$SUITE/out/a.json` and `$SUITE/out/cap-a` are the official
run and capture from the [setup](../docs/failures.md#reproduction) and
[the C0 checks](compat.md#reproduction), and `$SUITE/out/v67fix.json` the
fix-mode run of 0001 to 0067 from
[TRY-NEXT-RESET](try-next-reset.md#reproduction). The runners exit 1 because
failures remain. The comparisons should exit 0.

```sh
cd "$SUITE"
for mode in compat fix; do
  python3 tools/run_with_uvm.py --lock "out/2020.3.2-x79$mode.lock" \
    tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json "out/x79$mode.json"
done
cd "$KIRIMA_UVM"
python3 tools/full_output_uvm.py capture "$SUITE" --lock "$SUITE/out/2020.3.2-x79compat.lock" -- \
  --simulator kirimasim --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-x79compat" -j 4
python3 tools/full_output_uvm.py compare --expect-count 2729 "$SUITE/out/cap-a" "$SUITE/out/cap-x79compat"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/a.json" "$SUITE/out/x79compat.json"
expect=()
for id in $(awk -F, '$1 == "RAL" && $2 ~ /^L(010|023|046|051|057|060|109|110|112|114|122|123|124|132|134|135|136|139|140|141|152|153|155)$/ {print $3}' docs/failures.csv); do
  expect+=(--expect-fix "$id")
done
python3 tools/compare_runs.py --expect-count 2829 "${expect[@]}" \
  "$SUITE/out/v67fix.json" "$SUITE/out/x79fix.json"
```
