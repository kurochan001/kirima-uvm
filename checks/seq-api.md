# M3 SEQ-API — the accessors of the sequence library

[日本語](seq-api.ja.md) · [Patch 0009](../patches/0009-sequence-library-accessors.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 14.4.4.1 to 14.4.4.3 give `uvm_sequence_library` virtual
`get_` and `set_` methods for the selection mode and for the minimum and
maximum random counts. Until a setter is called, the getters return
`UVM_SEQ_LIB_RAND`, 10 and 10. 14.4.4.4 adds `get_num_sequences_executed`,
which returns the number of sequences executed, without the one that is
running.

UVM 2020.3.2 has only the public variables `selection_mode`,
`min_random_count` and `max_random_count` and the protected counter
`sequences_executed`, so code that calls the accessors does not compile.

In the fix mode, [0009](../patches/0009-sequence-library-accessors.patch) adds
the seven methods. They read and write the same variables, which stay public,
so code that uses the variables, and the configuration that the library reads
before it is randomized, work as before. Without the macro the official code
is compiled and each line keeps its number.

## Results on 24 December 2026

kirimasim cannot check this task. `uvm_sequence_library` uses two constructs
that kirimasim 0.7.0 does not support, an assignment pattern for an
associative array and a 16-bit `randc` variable, so the 42 other suite tests
that use the class are unsupported in every build. In the fix mode the 14
tests of the task get past the missing methods and stop at the same
constructs, so on the full suite they change from failures to unsupported
([details](#full-suite)).

We checked with Verilator 5.054 instead, through the suite's
`run_verilator.py` with `--all`. With the official release all 14 tests of the
task failed to build because the methods are missing. With the fix-mode build
of 0001 to 0010 all 14 printed their expected output. The other 42 suite
tests that use `uvm_sequence_library`, directly or through a shared fixture,
gave the same results with both builds: 33 matched and 9 had known
differences.

[`seq_api_controls.sv`](seq_api_controls.sv) calls the accessors when it is
built without a define, and reads and writes the variables and the protected
counter when it is built with `-DSEQ_API_VARIABLES`. On Verilator the
official release through the variables, and the fix-mode build both ways,
printed the same lines:

| Step | Result |
|---|---|
| Construct two libraries | `UVM_SEQ_LIB_RAND`, 10 and 10, with 0 sequences executed |
| Set `UVM_SEQ_LIB_USER`, 2 and 3 on one | The variables hold the new values; the other library keeps the defaults |
| Write the variables directly | The getters return the values written |
| Run a library with one member and both bounds at 3 | `sequence_count` is 3; the members see 0, 1 and 2 while they run, and 3 is returned after the run |

When `set_min_random_count` did not write the variable, the second line
showed a minimum of 10, and the library reported `SEQLIB/MIN_GT_MAX` before
the run. When `get_num_sequences_executed` added one, the first and last lines
changed.

### Full suite

On the full suite, with four workers, the default seed, `UVM_NO_DPI` and 900
seconds per test, the compatible-mode build of 0001 to 0010 gave the same
verdicts and reasons as the official release on all 2,829 tests, and the same
whole output on all 2,517 tests that print output. Compared with the fix-mode
build of 0001 to 0008 from [ENDIAN](endian.md#full-suite), the fix-mode build
of 0001 to 0010 changed 27 tests and nothing else:

- the 12 HDL-API tests of [HDL-API](hdl-api.md) now match;
- the thirteenth HDL-API test fails with the output difference of READ I032
  instead of the missing `get_slices`;
- the 14 SEQ-API tests are unsupported instead of failing, at the two
  constructs above.

It had 2,382 matches, 299 failures and 148 unsupported.

## Limits

- The official release does not reset the counter when a library is started
  again, so a second run continues from the first. 14.4.4.4 does not say
  whether it should, and no suite test covers it. 0009 keeps the official
  counter.
- A derived class that already declares one of the seven methods with another
  signature no longer compiles in the fix mode.
- kirimasim cannot run the controls or the tests of the task, because it
  does not support two constructs of `uvm_sequence_library`.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction). Start in the
repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "p10$mode" \
    patches/000[1-9]-*.patch patches/0010-*.patch
done
build() {
  (cd "$SUITE/third_party/uvm/$1" && verilator --binary --timescale 1ns/1ps \
    --top-module seq_api_controls +incdir+src -DUVM_NO_DPI $2 src/uvm_pkg.sv \
    "$KIRIMA_UVM/checks/seq_api_controls.sv" --Mdir "$3")
  "$3/Vseq_api_controls" | grep '^UT:'
}
build 2020.3.2 -DSEQ_API_VARIABLES /tmp/seq-official
build 2020.3.2-p10fix -DSEQ_API_VARIABLES /tmp/seq-fix-variables
build 2020.3.2-p10fix "" /tmp/seq-fix
```

Run the suite tests of the task with Verilator on the official release and
on the fix-mode build:

```sh
cd "$SUITE"
awk -F, '$1 == "SEQ-API" {print "tests/" $3 ".sv"}' "$KIRIMA_UVM/docs/failures.csv" > /tmp/seq-api-tests
python3 tools/run_verilator.py --all -j 2 $(cat /tmp/seq-api-tests)
python3 tools/run_with_uvm.py --lock out/2020.3.2-p10fix.lock \
  tools/run_verilator.py --all -j 2 $(cat /tmp/seq-api-tests)
```

The other tests that use the class are found with `grep`:

```sh
grep -rlE 'uvm_sequence_library|library_fixture92' tests --include='*.sv' |
  grep -vxF -f /tmp/seq-api-tests > /tmp/seq-lib-others
python3 tools/run_verilator.py --all -j 2 $(cat /tmp/seq-lib-others)
python3 tools/run_with_uvm.py --lock out/2020.3.2-p10fix.lock \
  tools/run_verilator.py --all -j 2 $(cat /tmp/seq-lib-others)
```

For the full suite, `$SUITE/out/a.json` and `$SUITE/out/cap-a` are the
official run and capture from the [setup](../docs/failures.md#reproduction) and
[the C0 checks](compat.md#reproduction), and `$SUITE/out/n8fix.json` the
fix-mode run of 0001 to 0008 from [ENDIAN](endian.md#reproduction). The
runners exit 1 because failures remain. The comparisons should exit 0.

```sh
cd "$SUITE"
for mode in compat fix; do
  python3 tools/run_with_uvm.py --lock "out/2020.3.2-p10$mode.lock" \
    tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json "out/p10$mode.json"
done
cd "$KIRIMA_UVM"
python3 tools/full_output_uvm.py capture "$SUITE" --lock "$SUITE/out/2020.3.2-p10compat.lock" -- \
  --simulator kirimasim --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-p10compat" -j 4
python3 tools/full_output_uvm.py compare --expect-count 2729 "$SUITE/out/cap-a" "$SUITE/out/cap-p10compat"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/a.json" "$SUITE/out/p10compat.json"
expect=()
for id in $(awk -F, '$1 == "HDL-API" && $3 !~ /ancestor_defaults/ {print $3}' docs/failures.csv); do
  expect+=(--expect-fix "$id")
done
for id in $(awk -F, '$1 == "SEQ-API" {print $3}' docs/failures.csv); do
  expect+=(--expect-unsupported "$id")
done
python3 tools/compare_runs.py --expect-count 2829 "${expect[@]}" \
  --expect-reason u18/test_reg_hdl_full_ancestor_defaults_standard_view79 \
  "$SUITE/out/n8fix.json" "$SUITE/out/p10fix.json"
```
