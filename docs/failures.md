# Official release failure analysis, 20 December 2026

[日本語](failures.ja.md) · [Development plan](development-plan.md) · [Work list](../TODO.md) · [381-case CSV](failures.csv)

This page preserves the original baseline. See the [M1 full comparison](../checks/README.md#full-suite) for patch 0001.

## Where to start

Accellera UVM 2020.3.2 on kirimasim gave **2,314 matches, 381 failures and
134 unsupported cases out of 2,829**. This is the baseline before Kirima UVM
changes. Matches include illegal designs rejected for the expected reason.

![The first bar covers all 2,829 tests. The second breaks down the 381 failures into 314 possible implementation differences and 67 interpretation cases.](diagrams/baseline.svg)

The first bar uses all tests as its denominator. The second covers failures
only. We track the 134 unsupported cases separately. For example, tests
skipped for lack of DPI support tell us nothing about the library's behavior.

Start with [the operation bits in `FLAGS`](development-plan.md#what-m1-should-show). Two tests pass pairs
of flags to the same API, and only one fails. Next, prioritize `MASK` because
a write that looks successful can change another byte. Four investigations
cover 56 cases between them, `MAP`, `SEQ-API`, `HDL-API` and `FIFO`.
When an API difference blocks compilation, check runtime behavior once the build succeeds.

### Observations and possible causes

| [Ledger](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/coverage/known_causes.json) category | Output differs (exit 0) | Output differs (exit 2) | Illegal design accepted | Total | Note groups |
|---|---:|---:|---:|---:|---:|
| Possible implementation difference `library` | 226 | 87 | 1 | 314 | 161 |
| Reading of the standard `interpretation` | 52 | 15 | 0 | 67 | 46 |
| Total | 278 | 102 | 1 | 381 | 207 |

Every failing ID and `inputs_sha256` matched its ledger entry. All review
statuses are `ai`. Matching category and identical notes in both languages
give 207 groups. One change may affect several groups, and a group may
contain several causes. **The number of confirmed defects is still unknown.**

- Ledger `kind` mainly reflects Verilator 5.054. Of the 102 cases exiting with
  code 2 here, 76 have ledger kind `build` and 26 have `runtime`. The `FIFO`
  example accesses a null handle during execution.
- Of 67 interpretation cases, 56 have competing readings (including three
  `PACK` cases). The test follows the printed form in ten more and the library
  does in one. See [known differences](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/docs/known-differences.md).
- Of 134 unsupported tests, the runner skipped 61 for lack of a DPI backend.
  The other 73 involve associative arrays and related features (42),
  `pre_randomize` (28), passing class properties by reference (2) and a
  random variable wider than 64 bits (1). The three cases assigned to `DPI` in the CSV
  ran with DPI disabled and failed.
- Of 344 internal errors in the [19 December nightly](https://github.com/kurochan001/kirimasim-uvm-tests/actions/runs/50532782627),
  288 became matches and 56 exposed earlier differences again on a build
  containing the [kirimasim #330 fix](https://github.com/kurochan001/kirimasim/issues/330).
  No exit 3 remained. We track other changes separately because the OS and build changed too.

## Eight cases rerun

We reran these cases on the official release with the simulator default seed
and explicit seeds 1 and 73. Each run had one match and seven failures.
All eight input fingerprints, verdicts and first differences recorded by
the runner agreed with the full run in all three configurations.

| Test | Observation | Next check |
|---|---|---|
| [FLAGS](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/tests/u05/test_field_op_rejects_combined_pack_unpack_flags.sv) | PACK with UNPACK did not increment the error count | Check whether the 5.7.2.2 predicate depends on the low bit |
| [COPY + COMPARE](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/tests/u05/test_field_op_rejects_combined_copy_compare_flags.sv) | The error was detected as expected | Keep this passing control with the low bit set |
| [MASK](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/tests/u18/test_rtl_field_frontdoor_write_preserves_unmodeled_byte.sv) | A high-byte write produced mask `11` instead of `10` | [#43](https://github.com/accellera-official/uvm-core/issues/43) read back `0x4300` against an expected `0x435D`. Detect the extra enable even when the data happens to match |
| [ABORT](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/tests/uF/test_run_test_pre_abort_callbacks_follow_component_cleanup_and_precede_final_aborted_state.sv) | The line reporting abort order differed | Trace the callback before the parent collects its result in [#42](https://github.com/accellera-official/uvm-core/issues/42) |
| [PACK](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/tests/uB/test_packer_byte_snapshot_preserves_payload_at_minimum_capacity.sv) | The byte-array round trip first differed at byte 4,089 | Check whether the minimum in [#44](https://github.com/accellera-official/uvm-core/issues/44) includes 64 bookkeeping bits. Compare 4,088, 4,089 and 4,096 bytes |
| [VIRTUAL](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/tests/uE/test_builtin_dispatcher_virtual_class_rejects_direct_construction.sv) | Direct construction was accepted | Check the virtual declaration in E.8.1 and the intended diagnostic |
| [MAP](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/tests/u18/test_map_direct_translation_big_fifo_empty_107.sv) | Two addresses were returned with zero valid bytes instead of four | Check the return value, array and failures in nested maps separately |
| [FIFO](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/tests/u18/test_register_fifo_auto_predicted_frontdoor_write_and_read_use_the_original_dut_queue.sv) | A null handle access caused exit 2 | Isolate initialization at construction from explicit `build()` |

The [existing investigations for #42–44](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/docs/uvm-findings.md)
provide small examples and version comparisons. Increasing capacity to
4,104 bytes in `PACK` is a control for bookkeeping overhead. The B.6.3
interpretation remains open.

### Larger groups

- **MAP** covers 17 cases with 18.2.4.16 as the first clause. Four of the 16 direct translations access a null handle through child maps. The seventeenth tests word addressing. One case citing this clause second belongs to `RAL`.
- **FIFO** covers 12 cases after construction under 18.8.3.1. Among 12 separate controls calling `build()`, seven matched, four still differed in prediction or update (`RAL`) and one raised a mirror interpretation question (`READ`). Rerun them after changing initialization.
- **SEQ-API and HDL-API** account for 27 ledger `build` cases. Separate selection and count controls in 14.4.4 from slice operations in 17.2.3.3. Test existing call patterns as well.

## Reading the CSV

Filter the [case index](failures.csv) by `task` equal to `FLAGS`. One row
remains. Follow it to [the test](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/tests/u05/test_field_op_rejects_combined_pack_unpack_flags.sv)
and the [next checks](development-plan.md#what-m1-should-show).

| Question | CSV columns | Reading the `FLAGS` row |
|---|---|---|
| Which investigation? | `task`, `group` | `FLAGS` in the [work list](../TODO.md), note group `L070` |
| Are the inputs identical? | `test`, `inputs_sha256` | Match the test ID and the full hash starting with `ccf5720e` |
| What happened? | `symptom` | `output` means exit 0 with output differing from the expectation |
| How did the ledger classify it? | `cause`, `ledger_kind`, `basis` | `library` suggests an implementation difference at `runtime`. The interpretation basis is blank |
| Where should I look? | `clauses`, `source_files` | 5.7.2.2 and `src/base/uvm_field_op.svh` in the official release |
| Who checked it? | `review` | `ai` means human review is pending |

The `group` prefix is L for library and I for interpretation. Numbers are
local to this snapshot, largest group first within each category, ties broken
by first test ID. Look up `<test>.sv`
in the [pinned test tree](https://github.com/kurochan001/kirimasim-uvm-tests/tree/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/tests).

`cause`, `ledger_kind`, `basis` and `review` come from the ledger. The run
supplies `symptom`. The ledger cites `clauses` and official `source_files`.
Empty fields indicate no corresponding entry. Routing checks interpretations,
documented deviations, DPI conditions, specific first clauses, build cases
and then remaining functional areas, in that order.

## Reproduction

Use the [suite revision](https://github.com/kurochan001/kirimasim-uvm-tests/tree/c033dfd97fdb4ce859d51c1c594e62e55d55aff4), [UVM lock](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/third_party/uvm.lock)
and [kirimasim 0.7.0 build revision](https://github.com/kurochan001/kirimasim/commit/1e4bf8f73a0c08eca301e146588d5ddc4b082501). The local run used macOS arm64,
AppleClang 21.0.0.21000401, `UVM_NO_DPI`, the default seed and a 900-second
timeout. Use Python 3.10 or later. Follow the [build instructions at the measured revision](https://github.com/kurochan001/kirimasim/blob/1e4bf8f73a0c08eca301e146588d5ddc4b082501/README.md#building)
and set `KIRIMASIM` to the absolute path of that executable.

Start in the Kirima UVM root. Use a fresh checkout under `out/` so that
any existing suite checkout stays on its current revision.

```sh
KIRIMA_UVM="$PWD"
SUITE="$KIRIMA_UVM/out/kirimasim-uvm-tests"
git clone --no-checkout https://github.com/kurochan001/kirimasim-uvm-tests.git "$SUITE"
git -C "$SUITE" checkout --detach c033dfd97fdb4ce859d51c1c594e62e55d55aff4
cd "$SUITE"
python3 tools/fetch_uvm.py
python3 tools/fetch_uvm.py --check
python3 tools/known_causes.py check
```

Run the full suite to rebuild the index. Exit 1 is expected for this baseline.

```sh
mkdir -p out
python3 tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 \
  --json out/baseline.json
```

For just the eight cases, use the following command. For the other runs, add
`--seed 1` or `--seed 73` and change the output filename for each.

```sh
python3 tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 \
  --json out/sample-default.json \
  tests/u05/test_field_op_rejects_combined_pack_unpack_flags.sv \
  tests/u05/test_field_op_rejects_combined_copy_compare_flags.sv \
  tests/u18/test_rtl_field_frontdoor_write_preserves_unmodeled_byte.sv \
  tests/uF/test_run_test_pre_abort_callbacks_follow_component_cleanup_and_precede_final_aborted_state.sv \
  tests/uB/test_packer_byte_snapshot_preserves_payload_at_minimum_capacity.sv \
  tests/uE/test_builtin_dispatcher_virtual_class_rejects_direct_construction.sv \
  tests/u18/test_map_direct_translation_big_fifo_empty_107.sv \
  tests/u18/test_register_fifo_auto_predicted_frontdoor_write_and_read_use_the_original_dut_queue.sv
```

Runner exit 1 means failures or unsupported cases. Investigate configuration
or execution problems on exit 2 before rerunning. In the same shell, return
to Kirima UVM to rebuild the index from the full result.

```sh
cd "$KIRIMA_UVM"
mkdir -p out
python3 tools/failure_index.py "$SUITE/out/baseline.json" \
  "$SUITE/coverage/known_causes.json" > out/rebuilt.csv
diff -u docs/failures.csv out/rebuilt.csv
```

The [index script](../tools/failure_index.py) stops on a missing ledger entry
or changed inputs for a failure. If the diff is nonempty, check the environment,
total count, seed and changed IDs. Use both full JSON results for an all-case
comparison because this CSV only indexes failures.

### Comparing a modified build

Continue in the same shell with the official result in `out/baseline.json`.
[`prepare_build.py`](../tools/prepare_build.py) copies the official release,
applies patches in order and writes a lock for B to the suite's `out/`. With
no patches, B has the same content as the official release. Here `b0` is a
suffix for the version name. For a patched build, choose another suffix and
list the patch files after it.

```sh
python3 tools/prepare_build.py "$SUITE" b0
cd "$SUITE"
python3 tools/fetch_uvm.py --lock out/2020.3.2-b0.lock --check
python3 tools/run_with_uvm.py --lock out/2020.3.2-b0.lock \
  tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 \
  --json out/b0.json
cd "$KIRIMA_UVM"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/baseline.json" "$SUITE/out/b0.json"
```

[`compare_runs.py`](../tools/compare_runs.py) exits with code 2 for mismatched
conditions, missing required fingerprints, empty runs or invalid verdicts.
`--expect-count 2829` also catches the same tests missing from both runs.
`--identical` exits with code 1 for any change in verdict or recorded reason.
Two different libraries can produce identical results. For M0 also check that
both `configuration.uvm_content_sha256` values match the official hash below
and the two version names differ.

By default a lost match, a new abnormal exit or a new diagnostic mismatch
reported by the runner gives code 1. Some changes, such as a different first
output mismatch on a failing test, are only listed. For M1, after saving the
patched run as `out/b1.json`, check the specific change expected.

```sh
python3 tools/compare_runs.py --expect-count 2829 \
  --expect-fix u05/test_field_op_rejects_combined_pack_unpack_flags \
  "$SUITE/out/baseline.json" "$SUITE/out/b1.json"
```

This returns 0 only if the named test changes from fail to pass and all other
verdicts and recorded reasons stay the same. A missing improvement or any
other change gives code 1. An absent ID gives code 2. Repeat `--expect-fix`
for multiple planned fixes. The runner records only the first difference.
Check error counts and reuse [separately](../checks/README.md).

### Measurement fingerprints

The original `all.json` was merged locally from three parts. This repository
omits that file and raw logs. A new run will have a different file hash due
to timestamps and other metadata.

| Input | SHA-256 |
|---|---|
| UVM `content_sha256` | `ffba52873952b4a6ecff5518d6cc1b84168d9f5b1ad3838c180dbc80ac1fc8ec` |
| kirimasim | `fccb8b976224770eab072f1acf6e9eeb7f8c08e11f9662de204b5672c54b7db9` |
| `runner_sha256` | `900dd01af6155ba2091af84c714c8910817d98cb62891cc2d951b8a6ce047e54` |
| `coverage/known_causes.json` | `d39d709e0e9356e37cc18bfb8f72907956bb299c9e1cefd241be8b2a7c905b89` |
| `all.json` | `4ca6be222c364720759d3126a132ac2607f617f5bd1d64f452aa22ada15f1283` |
