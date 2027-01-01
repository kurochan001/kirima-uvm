# Kirima UVM

We use AI to assist development. People decide specifications and acceptance. [AI policy](AI_POLICY.md)

[日本語](README.ja.md)

[Getting started](docs/getting-started.md) · [What the fix mode changes](docs/fix-mode-changes.md) · [Why it is faster](docs/speedups.md) · [Visual guide](docs/verification-guide.md) · [FAQ](docs/faq.md) · [Glossary](docs/glossary.md) · [Development plan](docs/development-plan.md) · [Work list](TODO.md) · [Patches](patches/README.md) · [Checks](checks/README.md)

[![License: Apache-2.0 WITH LLVM-exception](https://img.shields.io/badge/license-Apache--2.0%20WITH%20LLVM--exception-blue)](LICENSE)

### Use of commercial simulators and other commercial EDA tools

Commercial software licenses may restrict reverse engineering, use of a product to develop competing products, and publication of comparisons and evaluation results.

To avoid license violations, keep development independent and make verification reproducible, this project prohibits the following activities regardless of the license terms of any individual product.

- Running commercial simulators or other commercial electronic design automation (EDA) tools for the purpose of development, investigation, comparison, or verification within this project
- Comparing behavior, performance or results with those of these products
- Reverse engineering these products or investigating how they work internally
- Asking a third party to perform any of the above activities
- Using or posting output or diagnostics from these products

This prohibition also covers third-party results, anonymized excerpts and summaries. Sharing this material through file attachments or external links is also prohibited.

Base implementation and verification on published standards and specifications, minimal examples you create to reproduce the behavior, analytical solutions, independent reference models and [open-source tools approved by the project](docs/OPEN_SOURCE_TOOLS.md).

## Project overview

Kirima UVM is an independent project to improve both IEEE 1800.2-2020
conformance and simulation speed for SystemVerilog testbenches that use
the Universal Verification Methodology (UVM).
Our starting point is [Accellera UVM 2020.3.2](https://www.accellera.org/downloads/standards/uvm).
We build two modes from the same source: a compatible mode that behaves like
the official release but runs faster, and a fix mode that adds corrections
toward the standard.

## Why we started

Writing [kirimasim-uvm-tests](https://github.com/kurochan001/kirimasim-uvm-tests)
clause by clause raised questions. Why do some pairs of operation flags
trigger an error while others pass silently? Does the packer's minimum
capacity include its internal bookkeeping?

We started Kirima UVM to explore these questions in working code and to build a
library that follows the standard more closely, based on the official release.
We would also be glad to finish verification sooner. So the second goal is to
make the library faster while it stays just as faithful to the standard.

Where a requirement is clear, we make a small change and run the same tests on
the official release and on the changed library. Where the standard admits more
than one reading, we document the case for each and its impact on users.

## Compatible mode and fix mode

![The official release and 135 patches give one source. Without a macro only the ten performance patches work. KIRIMA_UVM_FIX_ALL adds 125 corrections.](docs/diagrams/modes.svg)

| Mode | Behavior | How to use |
|---|---|---|
| Compatible mode | Same as the official release, including known defects. Only the run time drops | Default (no macro) |
| Fix mode | Adds corrections toward the standard to the compatible mode | `KIRIMA_UVM_FIX_ALL`, or `KIRIMA_UVM_FIX_<task>` per task |

See [what the fix mode changes](docs/fix-mode-changes.md) for a testbench, and
the macro of each fix.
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

## Status on 25 December 2026

| Mode | Result with the patches 0001 to 0135 | Details |
|---|---|---|
| Compatible, without a macro | The same output as the official release in every comparison on kirimasim and Verilator. No load became slower | [Evaluation](docs/compatible-build.md) |
| Fix, with `KIRIMA_UVM_FIX_ALL` | 2,620 of 2,829 tests match, 306 more than with the official release, and no test that matched before fails. 61 still fail and kirimasim does not support 148. On Verilator, too, every two-state test that matches with the official release still matches | [Evaluation](docs/fix-build.md) |

![The fix mode matches 2,620 of 2,829 tests, the official release 2,314. Of the 381 failures of the official release 306 match now, 61 still fail and 14 cannot run on kirimasim.](docs/diagrams/results.svg)

This is a development version and no claim of conformance: nobody has approved
the expectations of the tests against the standard. The planned patches are
done. [Next](docs/development-plan.md#what-comes-next) come real testbenches,
other open-source simulators, a review of the expectations by people and reports
to Accellera.

### Run time

The diagram gives times relative to the official release. Both modes contain the
performance patches. The first row is a testbench that we did not write; the
others repeat a single operation.

![Time relative to the official release on kirimasim and Verilator. The whole small testbench takes about as long as before. Six operations are faster in both modes; items, objections and registers change little.](docs/diagrams/run-time.svg)

<details>
<summary>The numbers</summary>

0.5 is half the time. `<` marks an upper limit.

| | kirimasim: compatible | Fix | Verilator: compatible | Fix |
|---|---:|---:|---:|---:|
| [A small testbench](docs/load.md#a-testbench-that-we-did-not-write), whole run | 0.99 | 1.05 | 1.00 | 1.06 |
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

</details>

So the gain depends on what a testbench does. Many settings, overrides,
subscribers or packed arrays can make it much faster. The small testbench has
few of them and gained nothing. The fix mode took 5 to 6 percent longer there.
Other work ran on the machine, and differences of up to about 10 percent in
single operations are within the variation. We have not measured a large
testbench. Commercial simulators are
[out of scope](docs/development-plan.md#commercial-simulators-are-out-of-scope).

[Why the library is faster](docs/speedups.md) shows how to tell whether it helps
your testbench. See the times [of the compatible mode](docs/compatible-build.md#time-and-memory)
and [of the fix mode](docs/fix-build.md#time), and
[the share of the simulator](docs/simulator-costs.md).

### Get the library

The [releases](https://github.com/kurochan001/kirima-uvm/releases) hold the modified
library as one archive for both modes. [Getting started](docs/getting-started.md)
leads from the download to your own testbench. [Its README](release/README.md) shows how
to compile it and select a mode, and what we have not checked.
[Build the archive](release/BUILD.md) yourself from the official release and the
patches.

### What the patches change

| Patches | Subject |
|---|---|
| 0001 to 0008 | Flags of field operations, writes to a part of a register, the order of abort callbacks, register FIFOs, an abstract base sequence, block exclusion, nested address maps and big-endian buses |
| 0009 to 0017 | Accessors and declarations of the standard that the official release lacks |
| 0018 to 0028 | Printers, copiers, comparers and packers, callbacks and recording |
| 0029 to 0055 | Core classes: queues, reports, factory, ports, resources, objections, phases and components |
| 0056 to 0067 | Sequences and sequencers |
| 0068 to 0093 | Register models: memories, virtual registers, hooks, backdoors, predictors and bus operations |
| 0094 to 0117 | Questions that needed a decision or a closer reading of the standard |
| 0118 to 0127 | Performance, in both modes |
| 0128 to 0135 | Cases that kirimasim cannot run, such as [sequence libraries](checks/seq-lib.md), and that Verilator confirmed |

[The list of patches](patches/README.md) describes each one and links to its
checks. [The development plan](docs/development-plan.md#milestones) has the
history of the stages.

## Reading guide

| Question | Start here |
|---|---|
| How do I use the library? | [Getting started](docs/getting-started.md) |
| Will my testbench run faster? | [Why Kirima UVM is faster](docs/speedups.md#will-it-help-my-testbench) |
| What changes for my testbench in the fix mode? | [What the fix mode changes](docs/fix-mode-changes.md) |
| What comes next? | [The plan](docs/development-plan.md#what-comes-next) |
| How does it differ from similar projects? | [Related projects](docs/faq.md#are-there-related-projects) |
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

## Offline checks

From the repository root, check the index and the [tools](tools) with Git, Python 3.12+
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

![In the compatible mode every line of the output must equal that of the official release. In the fix mode the verdicts are compared with expectations from the standard, and no match may turn into a failure.](docs/diagrams/verification.svg)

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

The modified library in the releases contains files of Accellera UVM. They stay
under the license of the official release, Apache-2.0 without the exception.
See [third-party notices](THIRD_PARTY_NOTICES.md) for the sources of the
index and the materials used for verification.
