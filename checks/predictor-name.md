# M3 BUILD PREDICTOR-NAME — predictors of unregistered bus types

[日本語](predictor-name.ja.md) · [Patch 0017](../patches/0017-predictor-bus-type.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 19.3.1 declares `uvm_reg_predictor #(type BUSTYPE = int)`
and does not require `BUSTYPE` to be registered with the factory. To build
its type name, UVM 2020.3.2 creates a `BUSTYPE` through `BUSTYPE::type_id`
and keeps it in a `BUSTYPE` handle. A bus type without a registration macro
of its own inherits the `type_id` of the class above it, which creates that
class, so the assignment does not compile and no predictor of that type can
be declared (group L014).

In the fix mode, [0017](../patches/0017-predictor-bus-type.patch) keeps the
created object in a `uvm_object` handle. For a registered bus type the
object and the name are the same as before. Without the macro the official
code is compiled and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The 4 tests of the group declare predictors of unregistered packets and fail
to compile with the official release and the compatible-mode build. With
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_PREDICTOR_NAME`, all 4 matched their
expected output. The other 21 suite tests that name `uvm_reg_predictor`
gave the same results with and without the macro; we compared the fix-mode
builds of 0001 to 0016 and of 0001 to 0017, since earlier fix patches change
two of them.

[`predictor_name_controls.sv`](predictor_name_controls.sv) declares a
predictor of a registered packet, prints its type name and predicts one
write to an 8-bit register. Built without `-DPREDICTOR_NAME_OFFICIAL`, it
also declares a predictor of a packet class with no registration of its
own. The official release and the compatible-mode build with the define,
and the fix-mode build both ways, printed the same first line:

| Step | Result |
|---|---|
| Registered packet | `uvm_reg_predictor #(packet)`, mirror `'h5a` |
| Unregistered packet, fix-mode build without the define | `uvm_reg_predictor #(packet)`, mirror `'hc3` |

The predictor of the unregistered packet takes the name of the registered
class above it. The official release does not compile the control without
the define.

Verilator 5.054 printed the same lines as kirimasim for the official release
with the define and for the fix-mode build without it.

### Full suite

On the full suite, with four workers, the default seed, `UVM_NO_DPI` and 900
seconds per test, the compatible-mode build of 0001 to 0017 gave the same
verdicts and reasons as the official release on all 2,829 tests, and the same
whole output on all 2,517 tests that print output. Compared with the fix-mode
build of 0001 to 0012 from [DECLS](decls.md#full-suite), the fix-mode build
of 0001 to 0017 changed 15 tests and nothing else:

- the 12 BUILD tests of [ABSTRACT](abstract.md),
  [UNPACK-ENUM](unpack-enum.md), [SQR-IF-DEFAULT](sqr-if-default.md),
  [TYPE-ID](type-id.md) and PREDICTOR-NAME now match;
- three MAM tests of `uvm_mem_mam` that fail in both builds fail with other
  allocations. Running them on each fix-mode build from 0013 on showed that
  [0016](type-id.md#limits) changes them. Its registries change the random
  values of objects created later: adding one registered class of our own
  to the official release also changed the allocations of one of them.

It had 2,409 matches, 272 failures and 148 unsupported.

## Limits

- The name of a predictor of an unregistered bus type is that of the
  registered class above the bus type, as in the table. The official
  release has no name for it, since it does not compile.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "z17$mode" \
    patches/000[1-9]-*.patch patches/001[0-7]-*.patch
done
for run in 2020.3.2:-DPREDICTOR_NAME_OFFICIAL 2020.3.2-z17compat:-DPREDICTOR_NAME_OFFICIAL \
    2020.3.2-z17fix:-DPREDICTOR_NAME_OFFICIAL 2020.3.2-z17fix:-DNONE; do
  src="$SUITE/third_party/uvm/${run%%:*}/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=predictor_name_controls "+incdir+$src" \
    -DUVM_NO_DPI "${run#*:}" "$src/uvm_pkg.sv" checks/predictor_name_controls.sv |
    grep '^UT:'
done
```

For the full suite, `$SUITE/out/a.json` and `$SUITE/out/cap-a` are the
official run and capture from the [setup](../docs/failures.md#reproduction) and
[the C0 checks](compat.md#reproduction), and `$SUITE/out/r12fix.json` the
fix-mode run of 0001 to 0012 from [DECLS](decls.md#reproduction). The
runners exit 1 because failures remain. The comparisons should exit 0.

```sh
cd "$SUITE"
for mode in compat fix; do
  python3 tools/run_with_uvm.py --lock "out/2020.3.2-z17$mode.lock" \
    tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json "out/z17$mode.json"
done
cd "$KIRIMA_UVM"
python3 tools/full_output_uvm.py capture "$SUITE" --lock "$SUITE/out/2020.3.2-z17compat.lock" -- \
  --simulator kirimasim --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-z17compat" -j 4
python3 tools/full_output_uvm.py compare --expect-count 2729 "$SUITE/out/cap-a" "$SUITE/out/cap-z17compat"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/a.json" "$SUITE/out/z17compat.json"
expect=()
for id in $(awk -F, '$1 == "BUILD" && $2 ~ /^L(131|148|147|093|011|014)$/ {print $3}' docs/failures.csv); do
  expect+=(--expect-fix "$id")
done
for id in u18/test_mam_greedy_fresh_high_history_89 \
    u18/test_mam_nearby_uses_adjacent_space_after_reconfiguration \
    u18/test_mam_thrifty_reuses_released_space_after_reconfiguration; do
  expect+=(--expect-reason "$id")
done
python3 tools/compare_runs.py --expect-count 2829 "${expect[@]}" \
  "$SUITE/out/r12fix.json" "$SUITE/out/z17fix.json"
```
