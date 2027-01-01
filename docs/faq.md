# Kirima UVM FAQ

[README](../README.md) · [Glossary](glossary.md) · [Visual guide](verification-guide.md) · [日本語](faq.ja.md)

Before using a result as evidence, check the conditions in [open-source tools and approved uses](OPEN_SOURCE_TOOLS.md).

[Getting started](#getting-started) · [Reading results](#reading-results) · [Verification and reproduction](#verification-and-reproduction)

## Getting started

### How do Kirima UVM and kirimasim work together?

Kirima UVM changes the UVM library called by the testbench.
The kirimasim simulator runs the library and testbench.
[kirimasim-uvm-tests](https://github.com/kurochan001/kirimasim-uvm-tests) maintains the tests and expectations.

### How do the compatible and fix modes differ?

The compatible mode behaves like the official release, including its known defects, and only reduces run time.
The fix mode adds corrections toward the standard to the compatible mode, each enabled by its own macro.
Use the compatible mode to speed up an existing testbench and the fix mode to check behavior that follows the standard.
You select the mode with a macro when you compile; see [Getting started](getting-started.md).

### Why would we want behavior to differ from the official release?

Only the fix mode differs. The compatible mode takes the official release as its reference.
For the fix mode we derive expectations from the relevant IEEE 1800.2-2020 clauses.
For example, [FLAGS](../checks/README.md) examines why error reporting for two simultaneous operations depended on whether the pair included COPY.
The [development plan](development-plan.md) explains when to defer a decision if interpretations differ.

### Are there related projects?

On 26 December 2026 we found no public project that both speeds up the official
release without changing its behavior and offers corrections toward the standard
to choose from. Some share part of these aims.

| UVM in SystemVerilog | What it is | How Kirima UVM differs |
|---|---|---|
| [Accellera uvm-core](https://github.com/accellera-official/uvm-core) | The official release and our starting point | It values compatibility with earlier releases and keeps some differences from the standard, for example [#32](https://github.com/accellera-official/uvm-core/issues/32) and [#40](https://github.com/accellera-official/uvm-core/issues/40). With Kirima UVM the user chooses whether to correct them |
| [uvm-verilator](https://github.com/chipsalliance/uvm-verilator) | The official releases with changes for Verilator | Its changes are mostly C code for access to the HDL. It does not aim to correct or speed up UVM |
| [uvm-slang](https://github.com/jrudess/uvm-slang) | A fork that removes warnings of Slang | It cleans up code and does not aim to correct or speed up UVM |
| [A paper on a replacement for the config database](https://dvcon-proceedings.org/wp-content/uploads/1118-Avoiding-Configuration-Madness-The-Easy-Way.pdf) | A small and fast way to pass settings. The author measured 2 to 3 seconds instead of about 200 for 5,000 sets and gets | It is a different mechanism without type matching and precedence. The compatible mode speeds up the config database without changing it |

| UVM in other languages | What it is |
|---|---|
| [pyuvm](https://github.com/pyuvm/pyuvm) | An implementation in Python based on IEEE 1800.2. It uses cocotb |
| [uvm-python](https://github.com/tpoikela/uvm-python) | A port of UVM 1.2 to Python. It uses cocotb |
| [Embedded UVM](https://github.com/coverify/euvm) | A port of IEEE 1800.2-2020 UVM to D |

These do not run SystemVerilog testbenches as they are.

| Tests | Standard |
|---|---|
| [kirimasim-uvm-tests](https://github.com/kurochan001/kirimasim-uvm-tests) | UVM, IEEE 1800.2-2020. This project uses it |
| [sv-tests](https://github.com/chipsalliance/sv-tests) | The language SystemVerilog |

If you know of others, please [tell us](../CONTRIBUTING.md).

### Can I use UVM immediately after cloning this repository?

No. This repository holds the patches, the checks and the documents. The
modified library is a separate download on the
[release page](https://github.com/kurochan001/kirima-uvm/releases), and
[Getting started](getting-started.md) shows how to use it. To make it yourself,
follow [the build instructions](../release/BUILD.md).
Check compatibility with your own testbench before adopting the changes.

### How much faster is it?

That depends on the testbench. In the small testbench that we measured the
compatible mode made no difference and the fix mode took 5 to 6 percent longer.
Single operations take between a fiftieth of the time and the same time.
[This table](speedups.md#will-it-help-my-testbench) helps you to estimate your
own case.

### Which simulators work?

| Simulator | What ran | DPI |
|---|---|---|
| Verilator 5.054 | [All 2,821 two-state tests](fix-build.md#the-suite-on-verilator) in the fix mode, a sample in the compatible mode | Yes, for the tests that need it |
| kirimasim 0.7.0 and 0.7.2 | [All 2,829 tests](compatible-build.md#what-we-compared) in both modes; 0.7.0 does not support about 150 of them | No |
| iverilog-uvm and Xezim 0.11.8 | In the fix mode 2,829 tests on iverilog-uvm and 194 on Xezim; in the compatible mode little more than the [small test](getting-started.md#3-run-a-small-test). [Record](../checks/n5.md) | No |
| Commercial simulators | [Out of scope](development-plan.md#commercial-simulators-are-out-of-scope); whether it works is not known | – |

The patches contain no code for a particular simulator. Reports on other
open-source simulators are [welcome](../CONTRIBUTING.md). We do not accept
results from commercial simulators.

### How can I see which mode is active?

The library does not print its mode, because the output of the compatible mode
has to equal that of the official release. Look at the compile command: without
a macro that starts with `KIRIMA_UVM_FIX_` it is the compatible mode.
[The small test](getting-started.md#3-run-a-small-test) shows the difference in
a run.

### My test fails in the fix mode. What now?

Follow [these steps](getting-started.md#5-if-the-fix-mode-shows-a-new-error).
They find the fix behind a new message and show how to leave one out.

### Do seeds give the same random values as with the official release?

In the compatible mode yes, in every comparison that we ran. Some fixes change
random values, for example [0092](../checks/mam-policy.md) the places of memory
regions and [0129](../checks/seq-lib.md) the choices of a sequence library.

## Reading results

### Why do the reports show 381, 380 and 378 failures?

| Measurement | Match | Fail | Unsupported |
|---|---:|---:|---:|
| Original baseline, macOS arm64 | 2,314 | 381 | 134 |
| Official release, Linux x86-64 | 2,279 | 380 | 170 |
| Linux with 0001 | 2,280 | 379 | 170 |
| Linux with 0001 and 0002 | 2,281 | 378 | 170 |
| macOS arm64 with 0001 to 0135, fix mode | 2,620 | 61 | 148 |

Each row covers 2,829 cases. The first two rows differ in OS and simulator build.
One EXCLUDE failure in the original run was unsupported on Linux.
The [same-environment Linux comparison](../checks/mask.md#full-comparison) shows two improvements, FLAGS and MASK.
The [original CSV](failures.csv) preserves the initial measurement.

### Does each failure identify a bug in the official release?

No. Multiple tests can fail for the same reason. We also check the expectation, interpretation of the standard and simulator behavior.
The [baseline analysis](failures.md) separates observations from possible causes.

### How can more UVM_ERROR reports make a test pass?

The test expects a specific error for invalid input.
The [FLAGS sweep](../checks/README.md) distinguishes 240 calls that should report errors from 16 valid calls out of 256.
Unexpected errors still matter.

### Why read the register back if the mirror is correct?

When only the high byte is modeled, damage to the low byte is invisible in the mirror.
In the [illustrated example](verification-guide.md) both mirrors hold `0x43`, but full readback changes from `0x4300` to `0x435D`.
Checking bus byte enables also catches a stray write that happens to store the old value.

## Verification and reproduction

### Do both formal tools establish equivalence to the official library?

The checks so far cover the operation flag and byte enable predicates.
Both tools compared the models against the behavior the standard expects and found counterexamples for the old rules.
[Real UVM simulations](../checks/mask.md) exercise class execution, data packing and bus transfers.

For the compatible mode both tools show that the faster hash and packer
functions
[give the same results as the official ones](../checks/fast-functions.md#how-we-know-that-the-results-are-the-same).
The whole library is out of scope. Operations involving classes or execution order are checked by [whole-output comparison and differential tests](development-plan.md#how-to-speed-things-up).

### Does a green GitHub Actions Check mean all 2,829 cases passed?

No. [Check](../.github/workflows/check.yml) runs Python unit tests.
Run them locally from the repository root with the following command.

```sh
python3 -m unittest discover -s tests
```

The full simulations and comparison use a [separate procedure](../checks/mask.md#reproduction).

### Why can both suite runs exit with 1 while the comparison succeeds?

Each runner returns 1 because failures remain. The comparison checks that only the specified case improved and the other verdicts and reasons stayed the same.
With both result files present, the comparison returns 0 if all checks pass, including counts and input conditions.
Investigate interrupted runs and missing output separately.

### What should I check if my results differ?

Compare the test ID, input hash, UVM version, patch order, simulator build, seed, DPI setting and timeout.
If the difference persists, include the expected and observed behavior in a [report](../CONTRIBUTING.md).
