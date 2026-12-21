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
    B --> A["Official / before  11 enables both bytes"]
    B --> C["After  10 enables only the high byte"]
    A --> D["Low byte becomes 00"]
    C --> E["Low byte stays 5D"]
    D --> F["Read back 0x4300"]
    E --> G["Read back 0x435D"]
```

In the binary mask the left bit controls the high byte and the right bit
controls the low byte. A 1 writes that byte and a 0 preserves it. The low
byte on the bus contains zero for alignment. The old mask wrote that zero too.

| Observation | Official 2020.3.2 | Before (0001) | After (0001 + 0002) | Expected |
|---|---|---|---|---|
| Write status | Success | Success | Success | Success |
| High field mirror | `0x43` | `0x43` | `0x43` | `0x43` |
| Byte enables | `11` | `11` | `10` | `10` |
| Full DUT readback | `0x4300` | `0x4300` | `0x435D` | `0x435D` |

The official column comes from the [kirimasim-uvm-tests investigation](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/docs/uvm-findings.md#three-reports-to-accellera),
which observed these values with Verilator 5.054, kirimasim 0.6.1, Xezim 0.11.7 and
iverilog-uvm 13.0 devel at seeds 1 and 73. We measured the Before and After
columns with kirimasim 0.7.0 and Verilator 5.054. [The section below](#the-official-202032-release-without-patches)
describes what happens when the official release is used unchanged.

**What if the low byte started at zero?** Even a stray write of zero would
give the same readback of `0x4300` before and after the fix. Observing the
byte enables would still expose the unintended write.

### A field crossing a byte boundary also needs correctly aligned data

Writing `0x43` to bits [11:4] requires both bytes. The upper nibble belongs
in [11:8] and the lower nibble in [7:4]. In this test the remaining bits
of each enabled byte receive zeros.

| Stage | Mask | Readback | Interpretation |
|---|---|---|---|
| Official 2020.3.2 (inferred) | `01` | `0xAB30` | Expected to match 0001 only. Not run on the official release |
| 0001 only | `01` | `0xAB30` | The high byte stays unchanged |
| Intermediate mask fix | `11` | `0x4030` | The 4 lands in [15:12] |
| Final 0002 | `11` | `0x0430` | Both the mask and data placement are correct |

Patch 0002 pads the bit queue with zeros to a byte boundary before reversing
byte order. Byte enables protect whole disabled bytes. Bits outside the
field in an enabled byte can change.
[Seven real UVM controls and reproduction instructions](../checks/mask.md)

### The official 2020.3.2 release without patches

The official release behaves like 0001 alone for the high-field write: the
mask is `11` and the full readback is `0x4300`. The write and read both
report success and the mirror holds `0x43`, so a test that checks only the
mirror and status passes. In the full comparison on 21 December 2026, this
test also failed on the official release with the same recorded reason as
0001. Release 2020.3.1 gave the same values, and we reported the problem to
Accellera as [#43](https://github.com/accellera-official/uvm-core/issues/43).

The official release and 0001 agree because 0001 changes only
`src/base/uvm_field_op.svh`. It leaves `do_bus_access` in
`src/reg/uvm_reg_map.svh`, where the problem lies, untouched. Patch 0002 is
what fixes MASK in the official code.

We have not run the [seven additional controls](../checks/mask.md#simulation-on-21-december-2026)
on the official release. Inferring from the 0001-only measurements, only the
two fields that start at bit 0, [7:0] and [15:0], behave as expected. The
other five behave as follows.

| Field | Inferred official behavior | Measured with 0001 only (mask / readback) | Expected |
|---|---|---|---|
| [15:8] | Also enables the low byte and clears `5D` | `11` / `4300` | `10` / `435D` |
| [15:12] | Also enables the low byte and clears `5D` | `11` / `3000` | `10` / `305D` |
| [7:4] | Also enables the high byte and clears `AB` | `11` / `0030` | `01` / `AB30` |
| [11:4] | Leaves the high byte disabled, so the `4` is not written | `01` / `AB30` | `11` / `0430` |
| [8:7] | Correct mask, but the value for bit 8 lands in bit 9 | `11` / `0280` | `11` / `0180` |

With the official release, check the bus byte enables and a full RTL
readback, not the mirror or status, when an individually accessible field is
written through an adapter that supports byte enables.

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
number of reports **from 126 in the official release to 240**. The remaining
16 of 256 calls correctly selected zero or one operation. The official
release gave 126 reports on both kirimasim 0.7.0 and Verilator 5.054.
The PACK + UNPACK miss appeared in 2020.3.2. [In 2020.3.1 that pair also
raised the error count](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/docs/uvm-findings.md#a-combination-of-flags-that-stops-raising-an-error-in-202032).
[Operation bits](development-plan.md#what-m1-should-show) · [Measurements and reproduction](../checks/README.md)

## What formal checks tell us

Simulation checks only the inputs a test supplies: 256 calls for FLAGS
above and seven controls for MASK. A formal check extracts just the
decision rule into a small model and examines every possible input at once.
The standard of correctness is a reference rule that restates the
requirement of the standard in a different form. We compare both the
patched rule and the official rule against it.

```mermaid
flowchart TD
    S["Requirement of the standard"] --> R["Reference rule"]
    R --> Q{"Does it match the reference for every input?"}
    P["Patched rule"] --> Q
    O["Official rule"] --> Q
    Q -->|"Patched"| OK["Matches ・ no violation"]
    Q -->|"Official"| NG["Mismatch ・ concrete failing inputs"]
```

This helps the comparison with the official release in two ways. It finds
concrete inputs where the official rule is wrong without writing a test for
each one. It also confirms, across every input, exactly which inputs the
fix changes.

| Item | Inputs examined | Patched rule | Official rule |
|---|---|---|---|
| FLAGS | Every value of the low 20 flag bits (about 1.05 million) | Reports an error only when two or more operations are selected | Misses only multiple operations without COPY, such as `0xc00` (UNPACK + SET). The fix changes the answer for those inputs only |
| MASK | Every combination of byte offset 0–7, shift 0–63, width 1–64 bits, byte lane 0–31 and the stored and incoming byte values | Enables only bytes that overlap the field and keeps every other byte | Gives inputs that enable an extra byte and inputs that leave a needed byte disabled |

For MASK, the official rule is an old formula written to mimic the official
calculation. It gives the same masks as the 0001-only measurements in all
seven controls. Both models gave the same results with kirimasim-formal
(CaDiCaL 3.0.1) and kirimasim-formal-native (slang 12.2.0, Z3 5.3.3).

### Other checks cover what the models leave out

The models contain only the decision rules, so three checks divide the work.

| Check | Question it answers | What it cannot show alone |
|---|---|---|
| Formal check | Is the rule correct for every input? Where is the official rule wrong? | Execution of UVM classes, data reordering, adapter and bus behavior |
| Simulation (kirimasim 0.7.0, Verilator 5.054) | Does the real library behave as the model predicts? | Behavior for inputs that were not tried |
| Full comparison (2,829 tests) | Did the fix change the result of any other test? | Effects on features that no test covers |

For FLAGS, the error counts predicted from the decision rules (126 for the
official release and 240 for the patch) matched both simulators. The MASK
model, however, assumes that the write data is already aligned. When only
the mask had been fixed, the `4` written to [11:4] landed in [15:12].
Simulation found that problem, not the model.

### Reading the results

- BOUNDED_SAFE means that no violation was found up to the given depth.
  These models have no state, so a depth-2 check examines every input
  value. With the patched rules, both FLAGS assertions and all three MASK
  assertions were BOUNDED_SAFE.
- A counterexample gives specific inputs that violate an assertion.
  [The next section](#did-the-formal-checks-detect-the-errors-in-the-official-release)
  describes the counterexamples for the official rules.
- A cover checks whether a scenario can occur in the model. For FLAGS, the
  model reached PACK + UNPACK (`0x500`), where the official rule misses the
  error and the patch reports it. An assertion about a scenario that can
  never occur would pass without meaning anything.

### Did the formal checks detect the errors in the official release?

Yes. The checks ran on models that restate the official decision rules,
not on the official source itself. When the patched rule was replaced with
the official rule, every FLAGS and MASK assertion FAILED in both tools and
produced counterexamples.

| Item | Official rule in the model | Result |
|---|---|---|
| FLAGS | A direct restatement of the official `flag_check & !$onehot(flag_check)` | Both assertions FAILED. The `ap_rule` counterexamples differed by tool: `0xc00` (UNPACK + SET) and `0x854` (COMPARE + PRINT + RECORD + SET) |
| MASK | An old formula written to mimic the official calculation. It matches the measured masks in all seven controls | All three assertions FAILED, with counterexamples that enable an extra byte and others that leave a needed byte disabled |

For FLAGS, the checks also show exactly where the official release is
wrong. `ap_rule` shows that the patched rule follows the standard, and
`ap_delta` shows that the official and patched rules differ only for
multiple operations without COPY. So for every input, the official rule is
wrong exactly for multiple operations without COPY and right otherwise.

The old MASK formula was written by hand. It gives the measured masks in
all seven controls, but we have not proven that it equals the official code.

The formal checks also have limits.

- Simulation in [kirimasim-uvm-tests](https://github.com/kurochan001/kirimasim-uvm-tests)
  found the problems first. We used the formal checks afterwards to find,
  across every input, where each error occurs.
- The MASK model assumes that the write data is already aligned, so it
  cannot detect the [8:7] case where part of the value lands in bit 9. The
  mask itself is correct for that input. The 0001-only simulation of the
  seven controls found this error, and we infer that the official release
  has it too. The data placement change in 0002 fixes it.

See the [glossary](glossary.md#formal-verification) for terms, and [M1 FLAGS](../checks/README.md)
and [M2 MASK](../checks/mask.md) for the models and how to run them.

## Reading the full comparison

Results from 21 December 2026 on Linux x86-64 with kirimasim 0.7.0, the
default seed and DPI disabled.

| Library | Match | Fail | Unsupported | Improvement from preceding row |
|---|---:|---:|---:|---|
| Accellera UVM 2020.3.2 (no patches) | 2,279 | 380 | 170 | Baseline |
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
