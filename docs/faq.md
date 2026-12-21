# Kirima UVM FAQ

[日本語](faq.ja.md) · [README](../README.md) · [Glossary](glossary.md) · [Visual guide](verification-guide.md)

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
Mode selection arrives with [stage C0 of the plan](development-plan.md#compatible-mode-stages).

### Why would we want behavior to differ from the official release?

Only the fix mode differs. The compatible mode takes the official release as its reference.
For the fix mode we derive expectations from the relevant IEEE 1800.2-2020 clauses.
For example, [FLAGS](../checks/README.md) examines why error reporting for two simultaneous operations depended on whether the pair included COPY.
The [development plan](development-plan.md) explains when to defer a decision if interpretations differ.

### Can I use UVM immediately after cloning this repository?

This repository supplies patches and verification instructions.
Follow the [setup](failures.md#reproduction) to obtain the suite and official library, then prepare a separate copy while keeping the original intact.
The [MASK instructions](../checks/mask.md#reproduction) apply 0001 to `flags` and both 0001 and 0002 in order to `aligned`.
Check compatibility with your own testbench before adopting the changes.

## Reading results

### Why do the reports show 381, 380 and 378 failures?

| Measurement | Match | Fail | Unsupported |
|---|---:|---:|---:|
| Original baseline, macOS arm64 | 2,314 | 381 | 134 |
| Official release, Linux x86-64 | 2,279 | 380 | 170 |
| Linux with 0001 | 2,280 | 379 | 170 |
| Linux with 0001 and 0002 | 2,281 | 378 | 170 |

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

For compatible-mode speedups we plan to show that each faster function whose output depends only on its inputs is equivalent to the official one.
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
