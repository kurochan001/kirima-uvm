# M1 checks for field operation flags

[日本語](README.ja.md) · [M1 plan](../docs/development-plan.md#what-m1-should-show) · [Full comparison](../docs/failures.md#comparing-a-modified-build) · [Visual guide](../docs/verification-guide.md)

Use two checks for the same change. The formal model checks the decision to
report an error. The simulation calls the actual library and observes the
error count and reuse after `flush()`. Both are separate from the 2,829 tests.

## Expected difference

For 5.7.2.2, select any subset of COPY, COMPARE, PRINT, RECORD, PACK, UNPACK
and SET. The candidate B should report an error when at least two are set.
The [2020.3.2 predicate](../docs/development-plan.md#what-m1-should-show) in A
also requires COPY. The table gives predictions from the predicates.

| Operations selected | Combinations | Error on A | Error on B |
|---|---:|---|---|
| Zero or one | 8 | No | No |
| Multiple, including COPY | 63 | Yes | Yes |
| Multiple, excluding COPY | 57 | No | Yes |

## Results on 21 December 2026

We ran A and [patched B](../patches/0001-field-op-flags.patch) on Linux x86-64
with `UVM_NO_DPI` and the default seed. Testing each combination with and
without `UVM_CHECK_FIELDS` turns 57 missed combinations into 114 missed calls.

| Check | A | B |
|---|---|---|
| 256 calls on kirimasim 0.7.0 | 126 errors, 114 missed | 240 errors, none missed |
| 256 calls on Verilator 5.054 | 126 errors, 114 missed | 240 errors, none missed |
| RECORD reuse after `flush()` | 256 successful | 256 successful |
| 48 existing tests on kirimasim | 32 matches, 16 differences | 33 matches, 15 differences |

All errors had ID `UVM/FIELD_OP/SET_BAD_OP_TYPE`. We checked the operation lists
as well. A reported 63 combinations and B reported 120, each twice. Swapping the predictions
on kirimasim deliberately failed both runs with 114 mismatches each.

We ran the union of the 42 .sv files containing `uvm_field_op` under `tests/`
in the [pinned suite](../docs/failures.md#reproduction) and the eight examples,
with a timeout of 900 seconds per case. Only PACK + UNPACK changed to pass.
The other 47 verdicts and recorded reasons were unchanged. An unpatched copy
matched A on all 48. Reverse application restored the original files.
See the [full suite](#full-suite) for the separate 2,829-case comparison.

We checked the same model at depth 2 without assumptions using the revisions
linked below. The fork used CaDiCaL 3.0.1 and native used slang 12.2.0 and
Z3 5.3.3. Both reported `BOUNDED_SAFE` for `ap_rule` and `ap_delta` and
`COVERED` at sample 0 for all four covers. The VCD and JSON witnesses gave
`0x500`, `0x005`, `0x80002` and `0x800` in declaration order.

As a negative control, we changed B in a temporary copy to
`assign error_b = selected[0] && !single_op;`. Both tools reported `FAILED`
for both assertions. The fork returned `0xc00` for `ap_rule` and native
returned `0x854`. Both select multiple operations without COPY.

| SHA-256 | Value |
|---|---|
| kirimasim 0.7.0 Linux x86-64 | `c20cbe610f47766eed6e649af08620c7546619a7f4b1af62853283411baa0cb3` |
| B `content_sha256` | `4ac259d956578900cce788342997f967072dd90d0fa00900702cb1dc45192678` |

These results used the [earlier form of 0001](https://github.com/kurochan001/kirima-uvm/blob/c30fd19/patches/0001-field-op-flags.patch),
which added a line and was always active. In C0 it became a fix-mode patch
that keeps every line number; build B with `--mode fix --fix FLAGS` as below.
Its content SHA-256 is now `c7c246a4eb2ddfd3106a8514e667ecd5ca3ac91c23ae13f96ca4729efe165ff8`.
The [C0 comparison](compat.md) shows that the verdicts and reasons did not change.

## Full suite

On 21 December 2026 we ran 2,829 cases per library on Linux x86-64 using the
[pinned suite](../docs/failures.md#reproduction) and the kirimasim 0.7.0 binary
identified above. Both runs used four workers, the default seed, `UVM_NO_DPI`
and a 900-second timeout per case. We checked all IDs and input hashes against
the suite and verified matching runner, executable and judging settings.

| Library | Match | Fail | Unsupported | Total |
|---|---:|---:|---:|---:|
| A official 2020.3.2 | 2,279 | 380 | 170 | 2,829 |
| B with patch 0001 | 2,280 | 379 | 170 | 2,829 |

Only `u05/test_field_op_rejects_combined_pack_unpack_flags` changed from fail
to pass. The other 2,828 verdicts and recorded reasons were identical. There
were no new failures or unsupported cases. The 170 unsupported cases include
61 skipped for DPI and 109 involving unsupported simulator features. None
count as matches.

### Historical baseline

The [macOS arm64 baseline](../docs/failures.md) had 2,314 matches, 381 failures
and 134 unsupported cases. Both executables identify as 0.7.0, but the Linux
release [predates the measured build by 123 commits](https://github.com/kurochan001/kirimasim/compare/2171f3d256e4...1e4bf8f73a0c08eca301e146588d5ddc4b082501).
The unsupported count is 36 higher and includes array and container comparisons
and assignments. The environment also changed, so we cannot isolate a cause.
All 380 failures on A match the original CSV by ID, input hash and symptom.
The remaining entry, `uE/test_combined_access_wrapper_honors_block_exclusion_with_direct_controls`
(EXCLUDE), hit unsupported unpacked array assignment on both libraries.
It stays open for M2.

### Reproduce the comparison

Follow the [setup](../docs/failures.md#reproduction) for `KIRIMA_UVM` and `SUITE`.
Set `KIRIMASIM` to the [Linux x86-64 release executable](https://github.com/kurochan001/kirimasim/releases/tag/v0.7.0).
Start in the repository root. Skip preparation if the same `flags` build already
exists. Both runners returned 1 and the comparison returned 0. Use fresh output
paths when repeating the runs.

```sh
python3 tools/prepare_build.py --mode fix --fix FLAGS "$SUITE" flags patches/0001-field-op-flags.patch
cd "$SUITE"
python3 tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json out/a-full.json
python3 tools/run_with_uvm.py --lock out/2020.3.2-flags.lock \
  tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json out/flags-full.json
cd "$KIRIMA_UVM"
python3 tools/compare_runs.py --expect-count 2829 \
  --expect-fix u05/test_field_op_rejects_combined_pack_unpack_flags \
  "$SUITE/out/a-full.json" "$SUITE/out/flags-full.json"
```

## Check the model

[`field_op_flags.sv`](field_op_flags.sv) models the low 20 bits, including
the seven operations and `UVM_CHECK_FIELDS`. Higher bits and X/Z are outside
this model. Clearing the lowest set bit implements the one-hot test without
a system function. The reference independently adds the seven raw bits.

Run either command from the repository root with the corresponding executable
on PATH. Use a fresh output directory for each run. The commands target
[kirimasim-formal-native](https://github.com/kurochan001/kirimasim-formal-native/tree/1cecfc1441c5ddbf17314d57e6d51d0dad388bf1)
and [kirimasim-formal](https://github.com/kurochan001/kirimasim-formal/tree/5cca4536bf33f9ae9902353e4c453a467b581f0f).

```sh
mkdir -p out
kirimasim-formal-native field_op_flags 2 checks/field_op_flags.sv out/flags-native
kirimasim-formal field_op_flags 2 checks/field_op_flags.sv out/flags-fork
```

In each `report.json`, expect `ap_rule` and `ap_delta` to be `BOUNDED_SAFE`
and all four covers to be `COVERED`. The first assertion checks B against
the count. The second checks the exact set of inputs where A and B differ.
The covers exercise PACK + UNPACK, COPY + COMPARE, no operation and SET.
An unsupported input or inconclusive run leaves
the check open. The two samples check a stateless model. They say nothing
about the execution of UVM classes.

## Check the library

Start with the [prepared suite](../docs/failures.md#reproduction) and the
`SUITE` and `KIRIMASIM` paths from that procedure. From the Kirima UVM root,
run [the sweep](field_op_sweep.sv) on A. Prepare B in a separate copy with [0001](../patches/0001-field-op-flags.patch).
Skip preparation if that copy already exists.

```sh
run_field_op_sweep() {
  src="$SUITE/third_party/uvm/$1/src"
  shift
  "$KIRIMASIM" --timescale=1ns/1ps --top=field_op_sweep "+incdir+$src" \
    -DUVM_NO_DPI "$src/uvm_pkg.sv" checks/field_op_sweep.sv "$@"
}
run_field_op_sweep 2020.3.2 +EXPECT_OFFICIAL
python3 tools/prepare_build.py --mode fix --fix FLAGS "$SUITE" b1 patches/0001-field-op-flags.patch
python3 "$SUITE/tools/fetch_uvm.py" --lock "$SUITE/out/2020.3.2-b1.lock" --check
run_field_op_sweep 2020.3.2-b1
```

The plusarg selects the predicted behavior and has no effect on the library.
For an unpatched B use `+EXPECT_OFFICIAL` too. The sweep repeats the 128
combinations with `UVM_CHECK_FIELDS` added, checks whether the error count
rises and reuses the object for RECORD each time. Expected UVM errors are
displayed. Require exit 0 and the final `UT:` line with `calls=256`,
`model_mismatches=0` and `rule_differences=114` on A or `0` on the fixed B.
`errors` counts the reports from the tested calls. The sweep lists any
individual call that raised more than one error.
Keep the two original tests for their specific reuse and diagnostic checks.

For a speed optimization, compare equal outputs of the original and optimized
logic, including untouched bits around a packed field. Measure speed, report
ordering and side effects in simulation. For a correction, state the intended
difference explicitly as above.

To check both libraries with Verilator 5.054, run the following after preparation.

```sh
mkdir -p out
for version in 2020.3.2 2020.3.2-b1; do
  src="$SUITE/third_party/uvm/$version/src"
  verilator --binary -j 2 --output-groups 16 -CFLAGS -std=c++20 \
    --timescale 1ns/1ps --top-module field_op_sweep "+incdir+$src" \
    -DUVM_NO_DPI "$src/uvm_pkg.sv" checks/field_op_sweep.sv \
    --Mdir "out/obj-$version" -MAKEFLAGS 'OPT_FAST=-O0 OPT_SLOW=-O0' || exit 1
done
out/obj-2020.3.2/Vfield_op_sweep +EXPECT_OFFICIAL
out/obj-2020.3.2-b1/Vfield_op_sweep
```
