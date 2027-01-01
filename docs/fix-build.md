# M4 — Evaluation of the fix build

[日本語](fix-build.ja.md) · [M4 plan](development-plan.md#fix-mode-stages) · [Work list](../TODO.md#checks-by-task) · [Patches](../patches/README.md) · [Compatible build](compatible-build.md)

We ran the whole suite with all 125 fixes enabled. **Of the 381 tests that
failed with the official release, 306 now match, and no test that matched before
fails.** The other 75 are listed below with their reasons. This is a statement
about 2,829 tests, not about conformance to the whole standard.

## What the build contains

The fix build is the same source tree as the
[compatible build](compatible-build.md) with the macro `KIRIMA_UVM_FIX_ALL`. A
macro for each task, such as `KIRIMA_UVM_FIX_FLAGS`, enables only that fix.
[This list](fix-mode-changes.md#all-macros) names the macros, and each fix has a
page in [`checks`](../checks/README.md) with the clause, the controls and the
effect on existing testbenches. The lock of the build of 0001 to 0135 has the
`content_sha256`
`b99269b11caa2c9dbcb1aa77a37399167d236b8f6711378db3520de24591f564`.

## Results

We ran the 2,829 tests on 25 December 2026 on macOS arm64 with the local build
of kirimasim 0.7.0, the default seed and `UVM_NO_DPI`.

| | Official release | Fix build |
|---|---:|---:|
| Matches | 2,314 | 2,620 |
| Failures | 381 | 61 |
| Unsupported by kirimasim | 134 | 148 |

![The fix mode matches 2,620 of 2,829 tests, the official release 2,314. Of the 381 failures of the official release 306 match now, 61 still fail and 14 cannot run on kirimasim.](diagrams/results.svg)

The 14 tests that moved from failures to unsupported use `uvm_sequence_library`.
They compile now, but kirimasim lacks two constructs of that class. On Verilator
[all 14 match](../checks/seq-lib.md).

### By clause

A test counts once for each clause of IEEE 1800.2-2020 that it names, so the
rows overlap. The numbers show where tests exist and fail. They do not measure
how much of a clause is covered.

![Failures by clause, official release and fix mode. The register model drops from 149 to 11, clause 19 from 80 to 5, base classes from 79 to 24, reporting from 69 to 10.](diagrams/clauses.svg)

| Clause | Subject | Tests | Matches, official | Matches, fix mode | Failures, official | Failures, fix mode | Unsupported, fix mode |
|---|---|---:|---:|---:|---:|---:|---:|
| 1 | Overview | 53 | 45 | 51 | 8 | 2 | 0 |
| 5 | Base classes | 584 | 504 | 559 | 79 | 24 | 1 |
| 6 | Reporting | 413 | 327 | 386 | 69 | 10 | 17 |
| 7 | Recording | 111 | 89 | 102 | 22 | 9 | 0 |
| 8 | Factory | 113 | 97 | 106 | 11 | 2 | 5 |
| 9 | Phasing | 106 | 93 | 102 | 13 | 4 | 0 |
| 10 | Synchronization | 364 | 328 | 351 | 32 | 9 | 4 |
| 11 | Containers | 57 | 51 | 55 | 6 | 2 | 0 |
| 12 | TLM interfaces | 276 | 254 | 268 | 22 | 8 | 0 |
| 13 | Components | 244 | 204 | 220 | 31 | 7 | 17 |
| 14 | Sequences | 402 | 294 | 333 | 55 | 2 | 67 |
| 15 | Sequencers | 365 | 286 | 321 | 46 | 3 | 41 |
| 16 | Policy classes | 335 | 282 | 324 | 53 | 11 | 0 |
| 17 | Register layer overview | 131 | 76 | 124 | 48 | 0 | 7 |
| 18 | Register model | 866 | 688 | 826 | 149 | 11 | 29 |
| 19 | Register layer interaction | 544 | 426 | 501 | 80 | 5 | 38 |
| Annex B | Macros and defines | 371 | 286 | 304 | 43 | 17 | 50 |
| Annex C | Configuration and resources | 167 | 129 | 145 | 19 | 3 | 19 |
| Annex D | Convenience classes | 275 | 240 | 267 | 31 | 4 | 4 |
| Annex E | Test sequences | 89 | 77 | 85 | 8 | 0 | 4 |
| Annex F | Package scope | 415 | 350 | 375 | 45 | 12 | 28 |
| Annex G | Command line | 23 | 2 | 2 | 2 | 2 | 19 |

### By requirement

The
[requirement ledger](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/docs/requirements.md)
of the suite splits 2,062 of its 2,507 clause identifiers into 4,218 draft
requirements and links each of them to tests. It rates the other 445 identifiers
as structure or context.

| Tests of the requirement | Official release | Fix build |
|---|---:|---:|
| All match | 3,457 | 3,955 |
| At least one fails | 595 | 84 |
| None fails, but some are unsupported | 166 | 179 |

AI wrote the requirements, and nobody has approved the list or its completeness.
So the table gives no percentage of the standard. It leaves out Annex H, the
deprecated API.

### By task

| Task | Cases | Matches | Failures | Unsupported |
|---|---:|---:|---:|---:|
| `FLAGS` | 1 | 1 | 0 | 0 |
| `MASK` | 1 | 1 | 0 | 0 |
| `ABORT` | 1 | 1 | 0 | 0 |
| `FIFO` | 12 | 11 | 1 | 0 |
| `MAP` | 17 | 17 | 0 | 0 |
| `ENDIAN` | 12 | 12 | 0 | 0 |
| `EXCLUDE` | 1 | 1 | 0 | 0 |
| `VIRTUAL` | 1 | 1 | 0 | 0 |
| `SEQ-API` | 14 | 0 | 0 | 14 |
| `HDL-API` | 13 | 13 | 0 | 0 |
| `BUILD` | 38 | 28 | 10 | 0 |
| `RAL` | 73 | 70 | 3 | 0 |
| `SEQ` | 28 | 26 | 2 | 0 |
| `RECORD` | 32 | 31 | 1 | 0 |
| `CORE` | 64 | 59 | 5 | 0 |
| `PACK` | 3 | 3 | 0 | 0 |
| `DPI` | 3 | 1 | 2 | 0 |
| `DEVIATION` | 3 | 0 | 3 | 0 |
| `READ` | 53 | 26 | 27 | 0 |
| `TEXT` | 11 | 4 | 7 | 0 |
| Total | 381 | 306 | 61 | 14 |

## What is left open

The [work list](../TODO.md#checks-by-task) explains every group. In short, the
61 failures have these reasons:

| Reason | Cases | Groups |
|---|---:|---|
| The test prints its expected lines. The suite only lacks the declaration of the error that the test expects | 5 | L032, L066, L041 |
| The test creates a component in the run phase, which the constructor stops | 2 | L004, L055 |
| The test needs a review: it conflicts with another test or clause, or with its own description | 7 | L073, I007, I012, I021, I037 |
| The text of the standard on two macros and the ports needs a decision, or cannot be followed as printed | 11 | L007, L145, L088, L021 |
| A change would alter existing testbenches: address units, automatic configuration, the default map | 5 | L052, L038, L129 |
| Needs DPI, which these runs turn off | 3 | L067, I040 |
| Matches on Verilator. kirimasim evaluates one default argument with an earlier value | 1 | L158 |
| The standard allows more than one reading, and we kept that of the official release | 20 | I001, I009, I010, I011, I013, I016, I018, I024, I026, I027, I033, I034, I041 |
| A printed declaration that does not fit its own description | 7 | I005, I015, I019, I022, I028 |

## Cases that only Verilator shows

The suite records a library cause for 16 more tests that are not among the 381.
kirimasim cannot run 15 of them and matches one. On Verilator that one also
matches with the official release, and the others fail. With the fix build 13 of
the 15 match: [sequence libraries](../checks/seq-lib.md),
[the quit count](../checks/setting-reports.md),
[HDL paths](../checks/hdl-paths.md),
[ordinary characters in patterns](../checks/glob-literal.md) and
[expressions as field names](../checks/config-field.md). The other two, about
[default sequences](../checks/setting-reports.md), print the expected lines but
do not declare the error that the standard wants.

## Other simulators and DPI

- **kirimasim 0.7.2**, a public release: all 2,217 tests that match with the
  official release also match with the fix build. In all, 2,522 match.

### The suite on Verilator

Verilator 5.054 ran all 2,821 two-state tests with the fix build, each with the
seeds 1 and 73. Every test that matches with the official release also matches
with the fix build:

| Official release on Verilator | Tests | Matches, fix mode | Failures, fix mode |
|---|---:|---:|---:|
| Matches | 2,405 | 2,405 | 0 |
| Fails because of the library | 328 | 293 | 35 |
| Fails, and the standard allows another reading | 67 | 33 | 34 |
| Fails because of Verilator | 21 | 1 | 20 |
| Total | 2,821 | 2,732 | 89 |

The first column follows the suite's
[record of causes](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/coverage/known_causes.json).
We ran 222 of the tests with the official release ourselves. One matched
although the record names a library cause, and the table counts it as a match.
The others agree with the record. The 61 tests that need DPI ran with the
suite's DPI runners. 29 tests ran a second time with the regular expressions of
C and matched.

Of the 35 library cases that still fail, 26 are among the failures in the table
of reasons above and 2 are the default sequences. The other 7 match on
kirimasim:

- Six are about [links between recorders](../checks/link-freed.md). The required
  error appears, but the test then calls `$finish` and expects to stop at once.
  Verilator still runs the rest of that process, so the test prints one more
  line.
- One does not build, with the official release either, because of an internal
  error of Verilator.

All 14 cases of the index that kirimasim cannot run match here, and so does
L158.

## Time

### A testbench that we did not write

We ran
[the testbench of the VeeR EL2 data memory](load.md#a-testbench-that-we-did-not-write)
with the released build of 0001 to 0135. The table gives the time of a whole run
against the official release in the same repetition: the median and the range of
seven.

| Simulator | Compatible | Fix |
|---|---:|---:|
| kirimasim 0.7.2 | 0.99 (0.94–1.06) | 1.05 (0.96–1.19) |
| Verilator 5.054 | 1.00 (0.93–1.06) | 1.06 (1.02–1.20) |

The fix mode took 5 percent longer on kirimasim and 6 percent on Verilator,
where it was longer in each repetition. One loop needs 1 percent more
instructions of the kirimasim VM than with the official release. The output was
the same.

### Single operations

The table gives times relative to the official release, from
[the measurement of 0001 to 0127](compatible-build.md#time-and-memory). That
page has the times themselves and more loads.

| | kirimasim: compatible | Fix | Verilator: compatible | Fix |
|---|---:|---:|---:|---:|
| Config database set of a new scope, after 2,000 others | < 0.06 | < 0.05 | 0.02 | 0.02 |
| Pack, copy and unpack 256 bytes | 0.07 | 0.06 | 0.16 | 0.15 |
| Create an object, with 64 factory overrides | 0.41 | 0.40 | 0.68 | 0.64 |
| Config database get among 64 settings | 0.53 | 0.53 | 0.78 | 0.81 |
| Write to an analysis port with 8 subscribers | 0.69 | 0.68 | 0.16 | 0.16 |
| Create a component and run its phases | 0.85 | 0.85 | 0.95 | 0.96 |
| Pass one item to a driver, 16 sequences competing | 0.93 | 1.03 | 0.98 | 1.01 |
| Raise and drop an objection, 8 levels deep | 0.94 | 1.00 | 0.99 | 1.08 |
| Write and read one of 64 registers | 1.03 | 1.09 | 0.97 | 1.06 |
| Drive, observe and compare one random item | 1.02 | 1.09 | 1.05 | 1.13 |

The fix mode keeps the gains of the performance patches. The last four rows are
operations that the patches hardly speed up. There the fix mode took up to 13
percent longer than the official release, but all these ranges overlap. An item
passed among 16 sequences needs 9 percent fewer instructions than with the
official release, a register access 2 percent more, a random item 1 percent more
and an objection the same number.

Patches 0128 to 0135 add
[six instructions](../checks/config-field.md#full-suite) to a config database
`get`; an item and a whole environment take as many as before. Other work ran on
the machine during all these measurements.

## Limits

- 148 tests do not run on kirimasim. All of them ran on Verilator, where 144
  match. Two are the default sequences above, and two fail because of Verilator,
  with the official release too. The eight four-state tests match on kirimasim,
  and Verilator cannot check them.
- The expectations of the suite were derived and reviewed with AI. No person has
  approved them against the standard.
- Fixes change behavior on purpose. A testbench that relies on the official
  behavior can report new errors or run in another order. The pages of the fixes
  describe this.
- The archive selects the fix mode with a macro on the command line, where these
  runs set the macro in `src/kirima/mode.svh`. After preprocessing both are
  identical.
- The [archive that we distribute](../release/README.md), 2020.3.2-2, has
  [changes](../checks/n5.md) to 0075, 0077 and 0129 from after this evaluation.
  The [next section](#checks-of-202032-2) shows what we ran again.

## Checks of 2020.3.2-2

The changes to 0075, 0077 and 0129 make the fix mode work on iverilog-uvm and
Xezim. We also ran these checks again on kirimasim 0.7.0 and Verilator 5.054:

| Check | Result |
|---|---|
| kirimasim, 2,829 tests in the fix mode | The same verdicts and reasons as before the change: 2,620 match, 61 fail, 148 unsupported |
| kirimasim, 2,829 tests in the compatible mode | The same verdicts and reasons as with the official release |
| The C++ code that Verilator creates from the fix mode | It differs only where `uvm_sequence_library` builds the constraint of `select_randc`. The condition "at least 0" is gone, which makes no difference for an unsigned variable |
| Verilator, the 56 tests that use this class, in the fix mode with seeds 1 and 73 | All match |

The fix build has the `content_sha256`
`ac13d682faf05d513be7b908df38bebe2390bf9adb0485c52283c825d4d43380`.

## Reproduction

Get the suite and UVM as described for the
[compatible build](compatible-build.md#build-it-yourself), then build the fix
mode and run the suite with its lock. The runner exits 1 because failures
remain. The comparison names each test whose verdict changed.

```sh
python3 tools/prepare_build.py --mode fix "$SUITE" p135fix patches/00*.patch patches/01[0-2]*.patch patches/013[0-5]*.patch
lock="$SUITE/out/2020.3.2-p135fix.lock"
(cd "$SUITE" && python3 tools/run_with_uvm.py --lock "$lock" tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 6 --timeout 900 --json out/p135fix.json)
python3 tools/compare_runs.py --expect-count 2829 "$SUITE/out/official.json" "$SUITE/out/p135fix.json"
for tests in runner=cmdline runner=hdl runner=regex every=30; do
  python3 tools/full_output_uvm.py capture-verilator "$SUITE" --lock "$lock" "--$tests" --seeds 1 73 -j 4 --output "$SUITE/out/vl-p135fix-$tests"
done
(cd "$SUITE" && python3 tools/run_with_uvm.py --lock "$lock" tools/run_verilator.py --all --seeds 1 73 -j 4 --json out/vl-p135fix.json)
```

The commands in the loop print how many tests match. The last command runs every
two-state test on Verilator, takes hours and writes the verdicts to the JSON
file. It does not link DPI, so 61 tests do not build there. The loop runs 58 of
these. The other three fail with the official release, and the loop leaves them
out. We ran them with the suite's `run_verilator_cmdline.py` and the same lock.
