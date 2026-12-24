# Kirima UVM work list

[日本語](TODO.ja.md) · [Development plan](docs/development-plan.md) · [Failure analysis](docs/failures.md) · [Case index](docs/failures.csv)

**We work in [two modes, compatible and fix](docs/development-plan.md#goal-and-the-two-modes). [C0](checks/compat.md), which both modes need, is complete: the compatible-mode build matched the official release in verdicts, reasons and the whole output.** In C1 we made the [decisions](docs/development-plan.md#decisions-to-make-first) and [chose what to speed up from measured loads](docs/load.md). Next come the measurement with 2020.3.2, the first performance patch and M3.
In the fix mode, [M1 is complete](checks/README.md#full-suite), and M2 [MASK](checks/mask.md), [ABORT](checks/abort.md), [FIFO](checks/fifo.md), [MAP](checks/map.md), [ENDIAN](checks/endian.md), [EXCLUDE](checks/exclude.md) and [VIRTUAL](checks/virtual.md) are fixed. This completes M2: every test of the seven tasks has a result, and one FIFO test is deferred with its reason. M3 has begun with [SEQ-API](checks/seq-api.md), [HDL-API](checks/hdl-api.md), [ACTIVE-POLICY](checks/active-policy.md), [DECLS](checks/decls.md), five more BUILD fixes from [ABSTRACT](checks/abstract.md) to [PREDICTOR-NAME](checks/predictor-name.md), eleven RECORD fixes from [ROOT-NAME](checks/root-name.md) to [LINK-FREED](checks/link-freed.md), 27 CORE fixes from [QUEUE-EMPTY](checks/queue-empty.md) to [PHASE-RTE-THREADS](checks/phase-rte-threads.md), twelve SEQ fixes from [START-ITEM-ERROR](checks/start-item-error.md) to [TRY-NEXT-RESET](checks/try-next-reset.md), and 26 RAL fixes from [MEM-LOCATION-OFFSET](checks/mem-location-offset.md) to [FIELD-BYTE-LANES](checks/field-byte-lanes.md). In M0 the official release and an
unmodified copy gave the same result on all 2,829 tests.
The [development plan](docs/development-plan.md#milestones) gives the completion criteria. The figure shows the fix-mode stages.

![M0 checks the inputs. M1, M2 and M3 investigate 1, 45 and 262 cases respectively. The M4 rerun includes 73 cases reviewed in parallel from M0.](docs/diagrams/roadmap.svg)

## Compatible-mode work

The [development plan](docs/development-plan.md#compatible-mode) explains how we check that a build is identical to the official release.
Compare speedups with the [measurement plan](docs/performance.md#measurement-plan) and track them separately from the 381 cases in the index.

### C0 Mode selection

- [x] Rewrite 0001 and 0002 with `` `ifdef KIRIMA_UVM_FIX_<task> `` blocks and add the kind and macro name to their headers. Settle the macro names. Put the change notice on an existing blank or comment line instead of adding one. [How a fix patch keeps the official code](patches/README.md#how-a-fix-patch-keeps-the-official-code)
- [x] Add a mode option to `prepare_build.py` and record the mode and the enabled macros in the lock.
- [x] Add a tool that captures the whole standard output with another library and compares it after normalizing only the library directory name and temporary paths. Leave the suite unchanged. [`full_output_uvm.py`](tools/full_output_uvm.py)
- [x] Build a ledger of every `new`, `fork` and random call in `src/` with the enclosing function, whether it lies inside a region where the random state is restored, and the class. [Ledger](docs/compat-ledger.csv) from the 2020.3.2 source. The files named by the speedup report are rechecked in C1.
- [x] Add probes that record the random state, instance count and wake-up order at fixed points, and derived classes that log calls to virtual methods. [Probe](checks/compat_probe.sv)
- [x] Check automatically that the message macro lines in each patched file match the official release. [`check_lines.py`](tools/check_lines.py), run by `prepare_build.py`
- [x] Confirm that three deliberately incompatible builds (one temporary object removed, one `#0` dropped, one `new` added outside a restored region) are detected by the whole-output comparison or the probes. [The probe detected all three](checks/compat.md#deliberately-incompatible-builds) on three seeds.
- [x] Confirm that a build without macros is identical to the official release in verdicts, reasons and the whole output on all 2,829 tests, and that a fix-mode build has the same verdicts and reasons as 0001 + 0002 today. [Both agree](checks/compat.md#full-suite); the whole output matched on all 2,517 tests that print output.

### C1–C3 Speedups

- [x] Try 32-bit packing and unpacking on a temporary copy. Record the [preliminary results](docs/performance.md) and check the packed representation at all 32 offsets.
- [x] Make the eight [decisions to make first](docs/development-plan.md#decisions-to-make-first).
- [x] Prepare small loads with adjustable sizes and a measurement tool. Select targets from the breakdown by function and classify them as functions or stateful operations. See the [results with 2020.3.1 and the eight targets](docs/load.md).
- [ ] Repeat the [loads](docs/load.md) with 2020.3.2 and settle the targets and their order. Also record times on a steady host.
- [ ] Choose at least one real testbench and record compilation, simulation and total times and peak resident memory.
- [ ] Make a table-driven `uvm_oneway_hash` the first performance patch. Extract the official and faster function bodies mechanically and confirm them with an equivalence check and the whole-output comparison.
- [ ] Make the packer experiment reproducible with a versioned workload, patch, commands and output checks. Add mixed widths and capacity boundaries.
- [ ] Extract the packer function bodies mechanically from the official and faster versions and show with formal checks that they produce the same output for every input. Compare the extracted functions with the real ones in simulation.
- [ ] Add a random-stability control. Confirm that it detects a trial build that creates one extra object inside the library.
- [ ] Add differential tests that generate random sequences of config database and factory calls and compare return values and output between the builds. Add controls for access records and trace output.
- [ ] Compare the portable change on kirimasim and a second simulator. Rerun the full suite in both modes before and after each performance patch.
- [ ] Investigate any remaining simulator costs with kirimasim. Measure library-only, simulator-only and combined changes against the same baseline.

## Fix-mode work

### Done in M0 and M1

- [x] Match the existing official release run to the cause ledger and route 381 failures.
- [x] Reproduce the `FLAGS` [PACK + UNPACK failure](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/tests/u05/test_field_op_rejects_combined_pack_unpack_flags.sv) and [COPY + COMPARE control](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/tests/u05/test_field_op_rejects_combined_copy_compare_flags.sv) on the official release with the default seed and seeds 1 and 73.
- [x] In M0, repeat the official run and [verify that an unmodified comparison build agrees](docs/failures.md#comparing-a-modified-build) test by test.
- [x] Check expectations against 5.7.2.2 and select additional controls. Include `UVM_CHECK_FIELDS`, which has no operation bits and must not increment the error count.
- [x] Decide [where patches live and how to state the license](patches/README.md) of the official release lines they contain.
- [x] Before pushing the first patch, add the official `LICENSE.txt` and `NOTICE.txt` to `patches/`. Check the patch description and the notices in modified files.
- [x] Change only the check in `uvm_field_op::set`. Confirm that both pairs increment the error count and that the two tests still accept `UVM_RECORD` and `UVM_SET` respectively after `flush()`.
- [x] Save the full comparison and results for controls on a second simulator. Meet the M1 criteria before starting `MASK`.

### Priorities and investigations

One CSV row represents one test case. Cases with the same classification and
notes form a group. A `task` collects cases to investigate together. For example,
the 12 cases in the `FIFO` task share one note group.

| Stage | Priority | Tasks | Cases | Note groups | What to check first |
|---|---|---:|---:|---:|---|
| M1 | P0 | 1 | 1 | 1 | [Combined flags](docs/development-plan.md#what-m1-should-show) and controls |
| M2 | P1 | 7 | 45 | 10 | Unintended writes and differences in execution order |
| M3 | P2 | 7 | 262 | 146 | API differences and behavior after compilation |
| Parallel from M0 | R | 5 | 73 | 50 | 67 interpretation cases, 3 DPI cases and 3 documented deviations |
| Total | | 20 | 381 | 207 | Historical counts, including the corrected FLAGS case |

### Checks by task

| Priority | CSV task | Cases | Note groups | Investigation and evidence to collect |
|---|---|---:|---:|---|
| P0 | `FLAGS` | 1 | 1 | Test a minimal change to the 5.7.2.2 combined flag check. Verify error counts and object reuse. |
| P1 | `MASK` | 1 | 1 | [Fixed](checks/mask.md). Checked the write mask, DUT value and mirror independently. |
| P1 | `ABORT` | 1 | 1 | [Fixed](checks/abort.md). Traced child, parent, callback and final state under F.7.3.2 and counted the summaries. |
| P1 | `FIFO` | 12 | 1 | [Fixed](checks/fifo.md) in 11 cases. Checked construction, `build()`, writes, updates and mirrors against a DUT queue. The twelfth creates a component in the run phase and stops at `ILLCRT`; deferred to test review. |
| P1 | `MAP` | 17 | 2 | [Fixed](checks/map.md). Checked the effective width, the translation and the bus operations of child maps narrower and wider than the root. |
| P1 | `ENDIAN` | 12 | 3 | [Fixed](checks/endian.md). Checked the data, addresses and read order of split, wide and field accesses in both byte orders. |
| P1 | `EXCLUDE` | 1 | 1 | [Fixed](checks/exclude.md). Counted register and memory accesses and `reset_blk` calls under each exclusion. |
| P1 | `VIRTUAL` | 1 | 1 | [Fixed](checks/virtual.md). Direct construction no longer compiles in the fix mode; subclasses and factory overrides still work. |
| P2 | `SEQ-API` | 14 | 1 | [Fixed](checks/seq-api.md) and checked with Verilator; kirimasim does not support two constructs of the class. |
| P2 | `HDL-API` | 13 | 1 | [Fixed](checks/hdl-api.md) in 12 cases. The thirteenth now fails like its control in READ I032 and waits for that decision. |
| P2 | `BUILD` | 38 | 17 | Fixed 27 cases: [L008](checks/active-policy.md), [six declaration groups](checks/decls.md), [two abstract classes](checks/abstract.md) (L131, L148), [`uvm_unpack_enum`](checks/unpack-enum.md) (L147), [the default of `uvm_sqr_if_base`](checks/sqr-if-default.md) (L093), [four `type_id`s](checks/type-id.md) (L011) and [predictors of unregistered bus types](checks/predictor-name.md) (L014). Waiting for a decision: the fourth argument of `` `uvm_record_attribute `` (L007, 6 cases), which the six fourth-argument controls rely on; the bidirectional port defaults (L088), whose test also reads the slave base classes from the summary; the enum array field macros (L021, 3 cases), whose tests pass the array type as `T`; and the core service methods (L156), which need their own design. |
| P2 | `RAL` | 73 | 49 | Fixed 70 cases. The M2 fixes matched six: [0004](checks/fifo.md) (L055, L056), [0007](checks/map.md) (L125, L128) and [0008](checks/endian.md) (L127). Then came [the offset of memory locations](checks/mem-location-offset.md) (L010), [finding fields by name](checks/reg-field-by-name.md) (L023, L057), [the value that `set_coverage` returns](checks/coverage-previous.md) (L110, L112, L122, L124), [access rights in a map without the memory](checks/rights-unmapped.md) (L123, L135), [the names of the single-memory sequences](checks/mem-seq-names.md) (L152, L153), [the walk exclusion of blocks](checks/mem-walk-exclude.md) (L155), [value indices of register items](checks/reg-item-index.md) (L136), [the bytes of `bus2reg`](checks/tlm-bus2reg-bytes.md) (L139, L140, L141), [the width of virtual registers](checks/vreg-n-bytes.md) (L060), [the regions of virtual registers](checks/vreg-region.md) (L114, L132, L134), [maps of sub-blocks by name](checks/block-map-by-name.md) (L109), [inherited HDL defaults](checks/hdl-default-inherit.md) (L046, L051), [the order of register and field hooks](checks/reg-hook-order.md) (L049, L050), [address maps that hooks change](checks/hook-map.md) (L048, L119), [`post_write` of memories](checks/mem-post-write-order.md) (L118), [memory coverage sampling](checks/mem-sample-count.md) (L111), [inherited backdoors](checks/backdoor-inherit.md) (L120), [the mirror after a backdoor read](checks/backdoor-read-predict.md) (L142), [the encoding of user backdoors](checks/backdoor-codec.md) (L058, L059), [the post methods of virtual fields](checks/vreg-field-post-order.md) (L133), [the register that `pre_predict` selects](checks/predictor-target.md) (L137), [the kind of burst operations](checks/mem-bus-kind.md) (L053), [the bits of a bus operation](checks/bus-partial-bits.md) (L054), [the byte enables of wide registers in the predictor](checks/predictor-byte-enables.md) (L138), [the allocation policies of the memory manager](checks/mam-policy.md) (L009, L115, L116, L117) and [fields with their own bytes](checks/field-byte-lanes.md) (L047). The other three are deferred. Two ask for the address unit of a word-addressed map (L052): 18.2.4.6 gives it as `get_n_bytes`, which defaults to the narrowest bus up to the root, while the library counts offsets in the width of the map itself, so a change would move the registers of existing maps. In one (L055), the test creates a predictor during the run phase, which the `uvm_component` constructor [stops](checks/fifo.md). |
| P2 | `SEQ` | 28 | 13 | Fixed 24 cases: [the severity of the argument checks of `start_item`](checks/start-item-error.md) (L018), [the argument checks of `finish_item`](checks/finish-item-check.md) (L016), [the sequence methods that `finish_item` calls](checks/finish-item-calls.md) (L012), [the post hooks of a killed sequence](checks/kill-post-hooks.md) (L017), [the default of the response queue error reports](checks/response-report-default.md) (L040), [the automatic objection of stopped sequences](checks/stop-seq-objection.md) (L043), [the request FIFO of the push sequencer](checks/push-sqr-done.md) (L019), [user arbitration with one sequence](checks/arb-user-one.md) (L095), [the calculated depth](checks/seq-depth.md) (L092), [the reports of an item that are not enabled](checks/item-report-filter.md) (L091) and [`try_next_item` after the selected sequence ends](checks/try-next-reset.md) (L094). The two L041 tests print their expected lines after [the depth check](checks/response-depth-check.md), but the suite does not declare the error they expect. Deferred: the lock ordering of L042 (2 cases), which needs locks arbitrated like requests and granted only after the granted items complete. |
| P2 | `RECORD` | 32 | 21 | Fixed 21 cases: [the root name of printers](checks/root-name.md) (L106), [the radix setting](checks/radix-enabled.md) (L104), [the default name of `uvm_copier`](checks/copier-name.md) (L102), [deleting callbacks](checks/cb-delete.md) (L143), [a message limit of 0](checks/show-max.md) (L098), [depths above the maximum](checks/max-depth.md) (L103), [`UVM_PACK` and unpacking](checks/pack-pair.md) (L144) [the size limits of the packer](checks/pack-size.md) (L044, L101), [the recorder method of `` `uvm_record_int ``](checks/record-int.md) (L061), [the shallow recursion policy](checks/shallow.md) (L096, L099, L105) and [links after freeing](checks/link-freed.md) (L006). L013 needs a decision: tree and line printers leave out the type and size columns by default, and the standard enables them, so the change would alter the default output of both printers. L145 waits for the reading of `` `uvm_record_attribute `` in B.2.3.1 that the BUILD group L007 also needs. Six cases (L045, L097, L100, L107, L108) expect `flush` to restore the settings of printers, comparers, copiers and recorders. The official release leaves those calls out on purpose: `sprint` and `compare` call `flush` before each top-level operation, so restoring would discard settings made before the call. Needs a decision. |
| P2 | `CORE` | 64 | 44 | Fixed 53 cases: [popping an empty queue](checks/queue-empty.md) (L036, L083), [the state checks of field operations](checks/field-op.md) (L025, L026), [resetting report handler pairs](checks/report-reset.md) (L032, L072), [the list of objectors](checks/objectors.md) (L081), [heartbeats](checks/heartbeat.md) (L064, L080), [the default name of `uvm_time`](checks/time-name.md) (L069, L086), [the default verbosity of the package report functions](checks/report-verbosity.md) (L159), [the active state of transactions](checks/tr-state.md) (L028, L029, L030), [factory lookups by name](checks/factory-name.md) (L033, L034), [warnings from uninitialized streams](checks/stream-warn.md) (L074), [port type names, connection checks and the default index](checks/port-base.md) (L027, L071, L084), [resource pool lookups](checks/pool-lookup.md) (L149, L150), [freeing a component stream](checks/free-stream.md) (L089), [FIFO peeks to `get_ap`](checks/fifo-peek.md) (L037), [the precedence of `get_by_name`](checks/pool-precedence.md) (L062), [the radix of real fields](checks/real-radix.md) (L065), [the list of domains](checks/domains-list.md) (L076) [the callback iterator after the last callback](checks/cb-next.md) (L035), [an abstract component without a parent](checks/abstract-parent.md) (L075) [the default limit of `ready_to_end` iterations](checks/phase-ready-limit.md) (L063) [`find` on the node of the phase looked up](checks/phase-find.md) (L077) [`UVM_EQ` and `UVM_NE` with `UVM_PHASE_UNINITIALIZED`](checks/phase-wait.md) (L160), [the totals of intermediate objects in propagation mode 0](checks/objection-totals.md) (L082), [recording the transaction when it begins](checks/tr-begin-record.md) (L031), [the backward path through nested passthrough initiator sockets](checks/tlm2-pt-bw.md) (L085) and [threads spawned in `phase_ready_to_end`](checks/phase-rte-threads.md) (L090). One more L032 test, and with [the error check of the root](checks/root-guard.md) the two L066 tests, print their expected lines but fail because the suite does not declare the errors they expect. The L158 test matches on Verilator with 0035 but not on kirimasim, which evaluates a default argument that depends on an earlier argument of a static function with the value of the previous call. Decisions wait: the default members of the event pool (L079), whether `open_stream` returns null on a closed database (L073), which the library itself relies on for components and the report server, whether `apply_config_settings` calls `do_execute_op` before `set_local` (L039), since the official `set_local` already calls `do_execute_op`, and whether components may be renamed with `set_name` (L024), which the official release reports as illegal and which would need the parent to look up the child by its new name. Split the rest of base classes, reporting, TLM and resources by clause. |
| R | `PACK` | 3 | 3 | Review whether B.6.3 includes bookkeeping in capacity. Record direct and byte-array restoration separately. |
| R | `DPI` | 3 | 2 | Compare one pattern and two command-line cases with and without DPI. Document the required facilities. |
| R | `DEVIATION` | 3 | 2 | Check documented deviations 2 and 3 for default map selection and configuration application. Assess compatibility. |
| R | `READ` | 53 | 34 | Pair competing readings with discriminating examples. Start with output arguments on failed `try_get` and `try_peek`. |
| R | `TEXT` | 11 | 9 | Compare conflicting declarations, prose and uses. Record which side follows the printed form. |
| | Total | 381 | 207 | One assignment per test |

### Findings outside the index

- [ ] On a byte-addressed map with a bus wider than one byte, an individual field access adds the number of skipped bus words to the register address in address units, so a field in the second word of a 64-bit register on a 4-byte bus goes to `'h21` instead of `'h24`. Found by the [ENDIAN controls](checks/endian.md#limits); no suite test covers it.

### Working through a case

Fix patches written after C0 use `` `ifdef `` blocks from the start. Also confirm that the compatible-mode build stays identical to the official release.

1. Filter the CSV by `task` and `group`. Pick a representative case and a passing control. Split cases that share a note if they have different causes.
2. Record the clause, rationale for the expectation, observation on the official release and evidence that would rule out alternative explanations. Leave decisions open where human review is needed.
3. Record an owner, test IDs, before and after results, compatibility impact, remaining differences and a decision for each change. Keep individual outcomes even if one change fixes multiple tests.
4. Keep the original CSV as a baseline. Track progress in separate comparisons. Route findings to a library change, standards review, test review, simulator reproducer or documented environment requirement.
