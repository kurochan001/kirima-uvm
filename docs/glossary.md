# Kirima UVM glossary

[日本語](glossary.ja.md) · [README](../README.md) · [FAQ](faq.md) · [Visual guide](verification-guide.md)

[Libraries and tools](#libraries-and-tools) · [Registers and buses](#registers-and-buses) · [Test results](#test-results) · [Formal verification](#formal-verification)

## Libraries and tools

| Term | Meaning in this project |
|---|---|
| UVM (Universal Verification Methodology) | A methodology for building SystemVerilog verification environments. IEEE 1800.2-2020 specifies class and API behavior. |
| Official release or reference implementation | Accellera UVM 2020.3.2, the baseline library called by the testbench. |
| Kirima UVM | A project investigating conformance and performance improvements to the official release. We maintain changes as [patches](../patches/README.md). |
| Compatible mode | A mode that keeps the behavior of the official release, including output, random results and execution order, and only runs faster. Known defects are reproduced. It is the default, with no macro. |
| Fix mode | A mode that adds corrections toward the standard to the compatible mode. `KIRIMA_UVM_FIX_ALL` enables all corrections, `KIRIMA_UVM_FIX_<task>` a [single one](fix-mode-changes.md#all-macros). |
| Performance patch / fix patch | The first speeds up without changing behavior and applies to both modes. The second aligns behavior with the standard and applies only to the fix mode. |
| kirimasim / Verilator | Simulators that run the SystemVerilog testbench and UVM library. |
| kirimasim-uvm-tests | The [separate repository](https://github.com/kurochan001/kirimasim-uvm-tests) containing tests and expectations. Comparisons use the same revision. |
| DPI (Direct Programming Interface) | Connects SystemVerilog to code in languages such as C. The full comparison used `UVM_NO_DPI`. |
| Packer | The `uvm_packer` class converts object fields to a bit stream and back. [Performance experiments](performance.md) consider field width and repetition count. |
| Config database (`uvm_config_db`) | Stores settings by scope and field name. A component reads them with `get`. |
| Factory override | A rule that makes the factory create another type than the one requested. |
| Analysis port | Passes a transaction to every connected subscriber with one `write`. |
| Objection | Keeps a phase running until every component that raised it has dropped it. |
| Instructions of the kirimasim VM | The number of steps that kirimasim executes. It is the same in every run, unlike time, but [does not translate directly into time](speedups.md#the-ten-patches). |

## Registers and buses

In the [high-byte write example](../checks/mask.md), the model tracks eight bits of a 16-bit register.

| Term | Meaning and example |
|---|---|
| DUT (Design Under Test) | The circuit being verified. The example uses RTL with a register initialized to `0xAB5D`. |
| RAL (Register Abstraction Layer) | UVM models of registers and memories that let tests read and write without specifying bus protocol details. |
| Field | A range of bits treated as a unit. The example models [15:8] and leaves [7:0] unmodeled. |
| Mirrored value | The model's view of the DUT value. A high-field mirror of `0x43` tells us nothing about the unmodeled low byte. |
| Auto prediction | Updates the mirror from the results of accesses through the register map. |
| Frontdoor / backdoor | The frontdoor uses a normal access path such as the bus. The backdoor accesses design internals directly. |
| Adapter | Translates between UVM register operations and bus-specific transactions. |
| Byte enables | Per-byte write permissions. In this example binary `10` selects the high byte and `11` selects both. |
| Readback | A value read from the DUT after a write. Reading the whole register checks that the low byte still holds `0x5D`. |

## Test results

| Term | Interpretation |
|---|---|
| Pass or match | The observation meets the expectation. This includes rejecting invalid input as expected. |
| Fail or mismatch | An observation differs from the expectation. Check the library, test, interpretation of the standard and environment. |
| Unsupported | A required feature was unavailable in the environment, leaving behavior unverified. |
| Regression | A change makes existing behavior worse. We also investigate changed reasons even when the verdict stays the same. |
| Seed | Initial setting for random generation. Match it along with the simulator build and inputs when reproducing a run. |
| Input hash (`inputs_sha256`) | A fingerprint used to detect changed inputs under the same test ID. |
| M0–M4 | [Milestones](development-plan.md#where-we-are) of the fix mode. M0 prepares the comparison. M1 covers operation flags, M2 seven tasks including writes and execution order, M3 APIs and features, and M4 the evaluation. |
| C0–C4 | [Compatible-mode stages](development-plan.md#compatible-mode-stages). C0 adds mode selection, and C2 and C3 speed things up. |
| Whole-output comparison | Comparing the entire standard output with the official release, not only verdicts. Required for the compatible mode. |
| Random stability | Getting the same random results with the same seed. Changing how many objects or processes the library creates can break it. |
| FLAGS / MASK | [Work items](../TODO.md) for combined operation flags and byte selection during field writes, respectively. |

## Formal verification

The [visual guide](verification-guide.md) compares a decision rule extracted from the implementation with an independently defined expectation.

| Term | Interpretation |
|---|---|
| Bounded model checking (BMC) | Searches for inputs and states violating a property up to a specified depth. |
| Assertion (assert) | A property that should hold, such as preservation of a disabled byte during a write. |
| Counterexample | A sequence of inputs and states violating an assertion. It helps explain a `FAILED` result in these models. |
| Cover | Checks whether a specified situation can occur. `COVERED` means the tool found a witness. |
| BOUNDED_SAFE | No counterexample was found in the model through the selected depth. Behavior beyond that depth or outside the model remains unchecked. |
| Equivalence check | A check that two implementations give the same output for every input. In the compatible mode it compares the official function with the faster one, so the official defects are part of the expected behavior. |
