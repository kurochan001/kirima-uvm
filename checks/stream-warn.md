# M3 CORE STREAM-WARN — the warning for a stream that is not initialized

[日本語](stream-warn.ja.md) · [Patch 0038](../patches/0038-stream-uninitialized-warning.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 7.2.3.1 to 7.2.3.3 say that `uvm_tr_stream::get_db`,
`get_scope` and `get_stream_type_name` issue a warning when they are called
before `do_open` initializes the stream. UVM 2020.3.2 warns only while a flag
is set. The flag starts at 0, is set only by `free` and is cleared after one
warning, so a stream that was never opened gives no warning and a freed
stream gives one (group L074).

In the fix mode, [0038](../patches/0038-stream-uninitialized-warning.patch)
makes each of these calls report `UVM/REC_STR/NO_CFG` as a warning while the
stream is not initialized. The lines with the warning macros are unchanged.
Without the macro the official code is compiled and each line keeps its
number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The test of the group fails with the official release and the
compatible-mode build, and matched its expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_STREAM_WARN`. The other 117 suite
tests that use streams, databases, recorders or `begin_tr` gave the same
results with the builds of 0001 to 0038 in both modes, apart from the six
tests of [TR-STATE](tr-state.md) in the fix mode.

[`stream_warn_controls.sv`](stream_warn_controls.sv) queries a stream that
was never opened, then a stream opened by a database, and the same stream
after `free`. Each query calls the three methods twice, and a catcher counts
the `UVM/REC_STR/NO_CFG` warnings. The official release and the
compatible-mode build printed the same lines:

| Stream | Official release | Fix mode |
|---|---|---|
| Never opened | 0 warnings | 6 warnings |
| Opened | 0 warnings, its database, scope and type | the same |
| Freed | 1 warning | 6 warnings |

The values returned were the same in all builds.

Verilator 5.054 printed the same lines as kirimasim for the official release
and the fix-mode build.

### Full suite

On the full suite, with four workers, the default seed, `UVM_NO_DPI` and 900
seconds per test, the compatible-mode build of 0001 to 0038 gave the same
verdicts and reasons as the official release on all 2,829 tests, and the same
whole output on all 2,517 tests that print output. Compared with the
fix-mode build of 0001 to 0033 from [HEARTBEAT](heartbeat.md#full-suite), the
fix-mode build of 0001 to 0038 changed 14 tests and nothing else, and all 14
now match: the two of [TIME-NAME](time-name.md), the one of
[REPORT-VERBOSITY](report-verbosity.md), the six of [TR-STATE](tr-state.md),
the four of [FACTORY-NAME](factory-name.md) and the one of STREAM-WARN. The
build had 2,457 matches, 224 failures and 148 unsupported.

## Limits

- Code that queries an uninitialized or freed stream repeatedly gets one
  warning for each call in the fix mode.
- `uvm_recorder::get_stream` still warns only once. 16.4.3 words its warning
  the same way, but no suite test fails on it.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "w38$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-8]-*.patch
done
for lib in 2020.3.2 2020.3.2-w38compat 2020.3.2-w38fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=stream_warn_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/stream_warn_controls.sv | grep '^UT:'
done
```

For the full suite, `$SUITE/out/a.json` and `$SUITE/out/cap-a` are the
official run and capture from the [setup](../docs/failures.md#reproduction) and
[the C0 checks](compat.md#reproduction), and `$SUITE/out/r33fix.json` the
fix-mode run of 0001 to 0033 from [HEARTBEAT](heartbeat.md#reproduction). The
runners exit 1 because failures remain. The comparisons should exit 0.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "w38$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-8]-*.patch
done
cd "$SUITE"
for mode in compat fix; do
  python3 tools/run_with_uvm.py --lock "out/2020.3.2-w38$mode.lock" \
    tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json "out/w38$mode.json"
done
cd "$KIRIMA_UVM"
python3 tools/full_output_uvm.py capture "$SUITE" --lock "$SUITE/out/2020.3.2-w38compat.lock" -- \
  --simulator kirimasim --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-w38compat" -j 4
python3 tools/full_output_uvm.py compare --expect-count 2729 "$SUITE/out/cap-a" "$SUITE/out/cap-w38compat"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/a.json" "$SUITE/out/w38compat.json"
expect=()
for id in $(awk -F, '$1 == "CORE" && $2 ~ /^L(028|029|030|033|034|069|074|086|159)$/ {print $3}' docs/failures.csv); do
  expect+=(--expect-fix "$id")
done
python3 tools/compare_runs.py --expect-count 2829 "${expect[@]}" \
  "$SUITE/out/r33fix.json" "$SUITE/out/w38fix.json"
```
