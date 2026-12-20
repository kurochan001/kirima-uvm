# A visual guide to Kirima UVM verification

[日本語](verification-guide.ja.md) · [README](../README.md) · [Development plan](development-plan.md) · [Glossary](glossary.md) · [FAQ](faq.md)

**The mirror can be correct while a write destroys another byte in the register.**
A test can also start passing when UVM reports more errors. These two fixes
show which observations distinguish correct behavior from a missed defect.

## M2 MASK — How a high-byte write cleared the low byte

A 16-bit register starts at `0xAB5D`. The UVM register model describes only
the high byte. Writing `0x43` to that field should preserve the low byte
`0x5D`, leaving **`0x435D`** in the register.

```mermaid
flowchart TD
    W["Write 0x43 to the high field"] --> M["UVM mirror holds 0x43"]
    W --> B["Bus write data is 0x4300"]
    B --> A["Before  11 enables both bytes"]
    B --> C["After  10 enables only the high byte"]
    A --> D["Low byte becomes 00"]
    C --> E["Low byte stays 5D"]
    D --> F["Read back 0x4300"]
    E --> G["Read back 0x435D"]
```

In the binary mask the left bit controls the high byte and the right bit
controls the low byte. A 1 writes that byte and a 0 preserves it. The low
byte on the bus contains zero for alignment. The old mask wrote that zero too.

| Observation | Before (0001) | After (0001 + 0002) | Expected |
|---|---|---|---|
| Write status | Success | Success | Success |
| High field mirror | `0x43` | `0x43` | `0x43` |
| Byte enables | `11` | `10` | `10` |
| Full DUT readback | `0x4300` | `0x435D` | `0x435D` |

**What if the low byte started at zero?** Even a stray write of zero would
give the same readback of `0x4300` before and after the fix. Observing the
byte enables would still expose the unintended write.

### A field crossing a byte boundary also needs correctly aligned data

Writing `0x43` to bits [11:4] requires both bytes. The upper nibble belongs
in [11:8] and the lower nibble in [7:4]. In this test the remaining bits
of each enabled byte receive zeros.

| Stage | Mask | Readback | Interpretation |
|---|---|---|---|
| 0001 only | `01` | `0xAB30` | The high byte stays unchanged |
| Intermediate mask fix | `11` | `0x4030` | The 4 lands in [15:12] |
| Final 0002 | `11` | `0x0430` | Both the mask and data placement are correct |

Patch 0002 pads the bit queue with zeros to a byte boundary before reversing
byte order. Byte enables protect whole disabled bytes. Bits outside the
field in an enabled byte can change.
[Seven real UVM controls and reproduction instructions](../checks/mask.md)

## M1 FLAGS — Why reporting more errors made a test pass

`uvm_field_op::set` should report an error when a call selects multiple
operations. In the official 2020.3.2 release, two operations produced
different results depending on whether the pair included COPY.

```mermaid
flowchart TD
    A["Extract the seven operation bits"] --> B{"How many are set?"}
    B -->|"Zero or one"| C["Neither version reports an error"]
    B -->|"Two or more"| D{"Is COPY selected?"}
    D -->|"Yes"| E["Both report an error"]
    D -->|"No"| F["Official release misses the error"]
    F --> G["0001 reports the error"]
```

| Input | Extracted bits | Official release | With 0001 |
|---|---|---|---|
| UVM_CHECK_FIELDS alone | `0x000` | No error | No error |
| SET alone | `0x800` | No error | No error |
| COPY + COMPARE | `0x005` | Error | Error |
| PACK + UNPACK | `0x500` | Missed | Error |

For multiple operations, `!$onehot(flag_check)` returns a one-bit 1.
The original bitwise AND gives `0x005 & 1 = 1` but `0x500 & 1 = 0`, so
only the COPY bit matters. Patch 0001 uses logical AND in
`flag_check && !$onehot(flag_check)`. The left operand allows a valid
call with no operation bits to pass without an error.

We tried each of the 128 subsets of seven operations with and without
UVM_CHECK_FIELDS. Catching the 57 missed subsets without COPY raised the
number of reports **from 126 to 240**. The remaining 16 of 256 calls
correctly selected zero or one operation.
[Operation bits](development-plan.md#what-m1-should-show) · [Measurements and reproduction](../checks/README.md)

## How formal checks help compare against the official release

```mermaid
flowchart TD
    R["Define the expected behavior"] --> P["Model the decision rule"]
    R --> S["Exercise the same case in UVM"]
    P --> T["Inspect counterexamples and covers in both tools"]
    S --> U["Observe the bus, readback and reports"]
    T --> V["Compare predictions with observations"]
    U --> V
    V --> W["Compare verdicts and reasons for all 2,829 tests"]
```

| Method | Observations | Scope |
|---|---|---|
| kirimasim-formal (CaDiCaL) and kirimasim-formal-native (slang + Z3) | Each reported BOUNDED_SAFE for two FLAGS and three MASK assertions, and reached four covers per model | Decision rules at depth 2. Whole-library equivalence is outside scope |
| kirimasim 0.7.0 and Verilator 5.054 | Both agreed on 256 FLAGS calls and the MASK high-byte write | Real library and testbench behavior for those cases |
| Additional kirimasim checks | Two of seven MASK controls passed before and all seven passed after | Boundary cases and data placement outside the full suite |
| Full kirimasim comparison | Checked for changes to other tests | Verdicts and reasons with matching IDs, inputs and judging settings |

A **counterexample** gives specific inputs that violate an assertion.
Restoring the old MASK formula produced counterexamples for all three
assertions in both tools. A **cover witness** shows that a scenario is
reachable in the model. For example, showing that a high-byte-only write
can occur is separate from checking that every such write preserves the low byte.

## Reading the full comparison

Results from 21 December 2026 on Linux x86-64 with kirimasim 0.7.0, the
default seed and DPI disabled.

| Library | Match | Fail | Unsupported | Improvement from preceding row |
|---|---:|---:|---:|---|
| Accellera UVM 2020.3.2 | 2,279 | 380 | 170 | Baseline |
| 0001 | 2,280 | 379 | 170 | FLAGS |
| 0001 + 0002 | 2,281 | 378 | 170 | MASK |

Compared with the official release, **two failures became matches and
the other 2,827 verdicts and recorded reasons stayed the same**. The 170
unsupported cases include 61 DPI skips. None count as matches.

A match count alone can hide a change in how a test fails. An early M1
experiment reported errors for zero operations and stopped two already
failing MASK and FIFO examples early. This is why we also compare reasons.
The [original 381 failures](failures.md) came from a different simulator
build than the 380 failures in the first row.
