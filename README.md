# Kirima UVM

[日本語](README.ja.md)

[Visual guide](docs/verification-guide.md) · [Glossary](docs/glossary.md) · [FAQ](docs/faq.md) · [Development plan](docs/development-plan.md) · [Work list](TODO.md) · [Baseline](docs/failures.md) · [Patches](patches/README.md) · [M1 FLAGS](checks/README.md) · [M2 MASK](checks/mask.md) · [M2 ABORT](checks/abort.md) · [M2 FIFO](checks/fifo.md) · [M2 MAP](checks/map.md) · [M2 ENDIAN](checks/endian.md) · [M3 checks](TODO.md#checks-by-task) · [Performance](docs/performance.md) · [Compatible build](docs/compatible-build.md) · [Fix build](docs/fix-build.md)

[![License: Apache-2.0 WITH LLVM-exception](https://img.shields.io/badge/license-Apache--2.0%20WITH%20LLVM--exception-blue)](LICENSE)

Kirima UVM is an independent project to improve both IEEE 1800.2-2020
conformance and simulation speed for SystemVerilog testbenches that use
the Universal Verification Methodology (UVM).
Our starting point is [Accellera UVM 2020.3.2](https://www.accellera.org/downloads/standards/uvm).
We build two modes from the same source: a compatible mode that behaves like
the official release but runs faster, and a fix mode that adds corrections
toward the standard.

**M4: the fix build is evaluated.** With all 125 fixes, 306 of the 381 tests
that failed with the official release match, and no test that matched before
fails. [The evaluation](docs/fix-build.md) has the results by clause, the
reasons for the 61 failures that are left, the runs on Verilator and the limits.

**C4: the compatible build is evaluated.** The build of 0001 to 0127 gave the
same output as the official release in every comparison on kirimasim and
Verilator, and no load became slower. [The evaluation](docs/compatible-build.md)
shows how to build it, what we compared, the times and what is unchecked.
[Another page](docs/simulator-costs.md) separates the effects of the library and
the simulator.

**The first speedups.** Patches 0118 to 0127 work in both modes and change no result. Compared with the official release, creating a component takes 50 percent fewer instructions of the kirimasim VM, a config database get among 64 settings 82 percent fewer, a set 90 percent fewer, packing a 32-bit value 89 percent fewer, a create with 63 overrides 42 percent fewer and a write to 8 subscribers 41 percent fewer. Passing an item takes 12 to 20 percent fewer. See the measurements, times and checks of [the functions](checks/fast-functions.md) and [the stateful operations](checks/fast-state.md). The gain depends on the testbench: in [a small one that we did not write](docs/load.md#a-testbench-that-we-did-not-write) we could not measure any.

**Eight fixes beyond the index.** Patches 0128 to 0135 correct cases that
kirimasim cannot run: the static lists, the removal and the index constraints of
[sequence libraries](checks/seq-lib.md), libraries without a sequencer,
[two messages about settings](checks/setting-reports.md),
[the messages about HDL paths](checks/hdl-paths.md),
[ordinary characters in patterns](checks/glob-literal.md) and
[expressions as field names of settings](checks/config-field.md). Verilator
confirmed them. The preprocessed source of the compatible build is the same as
before, token by token.

**M3 continues.** Patches 0013 to 0017 make five more groups of tests build in the fix mode: classes that the standard does not declare abstract, the enum type of `uvm_unpack_enum`, the default type of the sequencer interface, `type_id` of four library classes and the bus type of the register predictor. Patches 0018 to 0028 correct the policies, callbacks and recording: the name of the first printed object, the radix setting and the maximum depth of printers, the name of a copier, deleting callbacks, the message limit of comparers, packing with `UVM_PACK` and oversized fields, the recorder method of `` `uvm_record_int ``, the shallow recursion policy, and links after freeing. Patches 0029 to 0055 correct core classes: popping an empty queue, the state checks of field operations, resetting report handlers, the list of objectors, heartbeats, the default name of `uvm_time`, the default verbosity of the package report functions, the active state of transactions, factory lookups by name, warnings from uninitialized streams, the type names, connection checks and default index of ports, the lookups and the precedence of the resource pool, freeing a component stream, FIFO peeks, the radix of real fields, the list of domains, the callback iterator after the last callback, creating an abstract component without a parent, the default limit of `ready_to_end` iterations, the error check of the root, `find` on the node of the phase looked up, waits for `UVM_PHASE_UNINITIALIZED`, the totals of intermediate objects in objection propagation mode 0, recording a transaction when it begins, the backward path of nested passthrough initiator sockets and threads spawned in `phase_ready_to_end`. Patches 0056 to 0067 correct sequences and sequencers: the argument checks of `start_item` and `finish_item`, the sequence methods that `finish_item` calls, the post hooks of killed sequences, the response queue settings, the objection of stopped sequences, the push sequencer, user arbitration with one sequence, the depth of items, the reports of items and `try_next_item` after a killed sequence. Patches 0068 to 0079 correct register models: the offset of memory locations, finding fields and maps by name, the value that `set_coverage` returns, access rights in a map without the memory, the names and the walk exclusion of the memory sequences, value indices of register items, the bytes that the TLM adapter converts, the width and regions of virtual registers, and inherited HDL defaults. Patches 0080 to 0088 correct their hooks, backdoors and predictor: the order of register and field hooks, address maps that hooks change, the order of the post hooks of memories and virtual fields, the coverage samples of memories, inherited backdoors, the mirror after a backdoor read, the encoding of user backdoors, and the register that `pre_predict` selects. Patches 0089 to 0093 correct bus operations and memory management: the kind of the operations of a burst, the bits that an operation transfers, the byte enables of wide registers in the predictor, the allocation mode and locality of the memory manager, and fields with their own bytes on the bus. Patches 0094 to 0100 settle seven questions that were waiting for a decision or a closer look: processes that wait on a reset event, `+` in patterns without DPI, the settings that `flush` restores, the columns of tree and line printers, the operations of the automatic configuration, new names for components, and core services with only the methods of the standard. Patches 0101 to 0110 settle ten questions of interpretation in which the text of the standard is clear enough: the number of streams and recorders, two names that the standard prints, disabled callbacks of events, the access of a memory in one address map, the first offset after a memory region, failed words of a wide register, the limit on `wait_for_relevant`, what the register sequences skip, the default design abstractions of ancestor blocks, and the setters of an unpacked payload. Patches 0111 to 0117 correct reports with the verbosity `UVM_NONE`, the root of a sequence without a parent, the number of bits in a packer, removing the frontdoor of a register, the schedule that `find` searches, the order in which locks are granted, and the events of every event pool. With 0001 to 0117 the fix mode matches 2,620 tests, 306 more than the official release, and the compatible-mode build still matches the official release in verdicts, reasons and the whole output ([results](checks/event-pool-defaults.md#full-suite)).

**M3 has begun.** Patches 0009 to 0012 add the standard accessors of `uvm_sequence_library` and `uvm_hdl_path_concat`, the stack of active policies of `uvm_object` and six declarations of the standard. With 0001 to 0012 the fix mode matches 2,397 tests, 83 more than the official release, and the compatible-mode build still matches the official release in verdicts, reasons and the whole output ([results](checks/decls.md#full-suite)). kirimasim does not support two constructs of the sequence library, so its 14 tests were checked with Verilator ([SEQ-API](checks/seq-api.md)).

**M2 complete.** [Patch 0008](checks/endian.md) keeps big-endian bus data in value order and makes 17 more tests match in the fix mode. With 0001 to 0008 the fix mode matches 2,370 tests, 56 more than the official release, and the compatible-mode build still matches the official release in verdicts, reasons and the whole output ([results](checks/endian.md#full-suite)).

**M2 FIFO, MAP, EXCLUDE and VIRTUAL fixed.** Patches 0004 to 0007 make 36 more tests match in the fix mode, and the compatible-mode build of 0001 to 0007 still matches the official release in verdicts, reasons and the whole output on the full suite ([results](checks/map.md#full-suite)).
[0004](checks/fifo.md) makes `uvm_reg_fifo` work after `new`, [0005](checks/virtual.md) makes `uvm_reg_mem_built_in_seq` abstract, [0006](checks/exclude.md) honors block exclusion in the combined access sequence, and [0007](checks/map.md) corrects the effective bus width and address translation of nested maps.

**C0 complete and M2 ABORT fixed.** A compatible-mode build matched the official release in verdicts, reasons and the whole standard output on the full suite ([C0 checks](checks/compat.md)).
[Patch 0003](patches/0003-run-test-abort-order.patch) calls the run-test `pre_abort` callbacks after the component hooks, in the order of F.7.3.2 ([checks](checks/abort.md)).

**M2 MASK fixed.** [Patch 0002](patches/README.md) preserves the low byte when writing the high byte.
The [Linux comparison](checks/mask.md) improved one case over [M1](checks/README.md).
The other 2,828 verdicts and recorded reasons stayed the same. With both patches,
2,281 matched, 378 failed and 170 were unsupported. The [historical baseline](docs/failures.md)
used a different simulator build. No release or conformance claim yet.

![Comparison plan. Run the same tests on the official release A and a separate copy B. Check verdicts and diagnostics before and after a single change to B.](docs/diagrams/comparison.svg)

## Reading guide

| Question | Start here |
|---|---|
| How can a correct mirror hide a corrupted register? | [Visual guide to MASK, FLAGS and the full comparison](docs/verification-guide.md) |
| What differed on the official release? | [Results breakdown](docs/failures.md) · [381-case CSV](docs/failures.csv) |
| How do we investigate one difference? | [Read the CSV](docs/failures.md#reading-the-csv) → [Inspect the operation bits](docs/development-plan.md#what-m1-should-show) |
| What can formal verification check? | [How it fits with the other checks](docs/verification-guide.md#what-formal-checks-tell-us) · [M1 predicate model and UVM simulation](checks/README.md) · [M2 MASK](checks/mask.md) |
| How do the compatible and fix modes differ? | [The two modes](docs/development-plan.md#goal-and-the-two-modes) · [Patch kinds and mode selection](docs/development-plan.md#patch-kinds-and-mode-selection) |
| What comes first and how do we know it's done? | [Work list](TODO.md) · [Milestones and completion criteria](docs/development-plan.md#milestones) |
| When did the packer run faster? | [Timings and test conditions](docs/performance.md) |
| What does the compatible build bring, and what is unchecked? | [Evaluation of the compatible build](docs/compatible-build.md) · [What the simulator contributes](docs/simulator-costs.md) |
| What does the fix build correct, and what is left open? | [Evaluation of the fix build](docs/fix-build.md) |
| How can I check the results? | [Offline checks](#offline-checks) · [Repeat the simulation](docs/failures.md#reproduction) |

## Why we started

Writing [kirimasim-uvm-tests](https://github.com/kurochan001/kirimasim-uvm-tests)
clause by clause raised questions. Why do some pairs of operation flags
trigger an error while others pass silently? Does the packer's minimum
capacity include its internal bookkeeping?

We started Kirima UVM to explore these questions in working code. We'll run
the same tests against the official release and each small change that
brings behavior closer to a clear requirement. Where the standard admits
more than one reading, we'll document the case for each and its impact on users.

## Compatible mode and fix mode

| Mode | Behavior | How to use |
|---|---|---|
| Compatible mode | Same as the official release, including known defects. Only the run time drops | Default (no macro) |
| Fix mode | Adds corrections toward the standard to the compatible mode | `KIRIMA_UVM_FIX_ALL`, or `KIRIMA_UVM_FIX_<task>` per task |

In the compatible mode we check that not only verdicts but the whole standard
output, random results and execution order match the official release. When
we speed up a function whose output depends only on its inputs, formal checks
show that it matches the official function. In the fix mode we document the
clause and the impact on users, and each correction can be enabled by its own
macro. [0001](patches/0001-field-op-flags.patch) to
[0117](patches/0117-event-pool-defaults.patch) and
[0128](patches/0128-sequence-library-static.patch) to
[0135](patches/0135-config-field-expression.patch) are fix patches.
Without a macro they compile the official code; see
[how to select the mode](patches/README.md)
and [the C0 checks](checks/compat.md). [0118](patches/0118-oneway-hash.patch) to
[0127](patches/0127-packer-arrays.patch) are performance patches and work in both
modes.

We'll test portable SystemVerilog changes on multiple simulators.
Then we'll measure what [kirimasim](https://github.com/kurochan001/kirimasim)
can accelerate further. Our [32-bit packer experiment](docs/performance.md)
shows why we measure both short tests and sustained workloads.

## Offline checks

From the repository root, check the index and the [tools](tools) with Git, Python 3.10+
and the standard library. These checks run offline without a simulator.

```sh
python3 -m unittest discover -s tests
python3 tools/failure_index.py --help
```

The first command checks the CSV totals, agreement with both work lists,
detection of changed inputs and the tools that
[prepare and compare a modified build](docs/failures.md#comparing-a-modified-build). The second describes the two JSON files
the generator expects. To repeat the simulation and rebuild the CSV, follow the
[reproduction instructions](docs/failures.md#reproduction).

## Verification approach

In the fix mode we use an independent test suite with expectations derived
from the standard and compare results across simulators. In the compatible
mode we run the same tests on the official release and the compatible build
and check that the whole output is identical. For each difference we record
the clause, test, library and simulator versions, and run settings, then check
the implementation, possible interpretations, the test and the environment.

## Contributing

See [how to contribute](CONTRIBUTING.md) for reporting a difference or
proposing a change. Report [security issues](SECURITY.md) privately.

## License

Kirima UVM uses the Apache License 2.0 with LLVM Exceptions
(`Apache-2.0 WITH LLVM-exception`). See [LICENSE](LICENSE) and the
[reading copies](LICENSE.md). “The kirima-uvm Authors” refers to the
contributors in the Git history.

The Accellera library is obtained separately under its own license.
See [third-party notices](THIRD_PARTY_NOTICES.md) for the sources of the
index and the materials used for verification.
