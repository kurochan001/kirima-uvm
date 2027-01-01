# M3 SEQ SEQ-LIB — sequence libraries

[日本語](seq-lib.ja.md) · [Patch 0128](../patches/0128-sequence-library-static.patch) · [Patch 0129](../patches/0129-sequence-library-index.patch) · [Patch 0130](../patches/0130-sequence-library-no-sequencer.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages) · [N5 checks](n5.md)

## What changed

kirimasim does not support two constructs of `uvm_sequence_library`, so the
[index of failures](../docs/failures.md) does not hold these cases. We found
them with Verilator.

- **Static lists** ([0128](../patches/0128-sequence-library-static.patch),
  `SEQ_LIB_STATIC`): IEEE 1800.2-2020 14.4 and B.3.2 make a sequence that is
  registered with a library type available in every instance of the type and of
  its subtypes. The constructor in 14.4.2 only calls `super.new`. In UVM
  2020.3.2 such a subtype gets only the sequences of `uvm_sequence_library`
  itself, unless its constructor also calls `init_sequence_library`, which the
  standard does not define.
- **Removing** (also 0128): 14.4.5.5 says that `remove_sequence` updates all
  instances if the type was registered statically, and that it warns if the type
  is not registered. The official method changes one instance and never warns.
- **Index constraints** ([0129](../patches/0129-sequence-library-index.patch),
  `SEQ_LIB_INDEX`): 14.4.4.7 and 14.4.4.8 constrain `select_rand` and
  `select_randc` to valid indices. The official constructor disables both
  constraints, so a subclass that randomizes the variables gets indices outside
  the list.
- **No sequencer** ([0130](../patches/0130-sequence-library-no-sequencer.patch),
  `SEQ_LIB_NO_SEQUENCER`): 14.2.3.1 lets a sequence start without a sequencer.
  The official library reports a fatal error, even if none of its members needs
  one.

In the fix mode the base constructor reaches the lists of the subtypes. A list
holds each type once, because 14.4.5.1 ignores a type that is already
registered; a constructor that still calls `init_sequence_library` therefore
adds nothing twice. `remove_sequence` removes a static type from the list and
from every instance. A type of a base library that is removed through a subtype
stays in the base library and disappears from the one instance only. Both index
constraints are enabled, and a library runs without a sequencer.
`UVM_SEQ_LIB_ITEM` still needs one.

## Results on 25 December 2026

We used Verilator 5.054 on macOS arm64 with the seeds 1 and 73 and `UVM_NO_DPI`.

In the suite, 79 tests use a sequence library or a default sequence. The nine
tests that these patches address fail with the official release and with the
compatible-mode build and match with the fix build.

| Build | Matches of 79 |
|---|---:|
| Official release and compatible-mode build, with the same reasons | 53 |
| Fix mode with 0001 to 0135 | 76 |

Besides the nine, 14 tests match because of the methods that [0009](seq-api.md)
added. Of the last three, two are about [default sequences](setting-reports.md)
and one needs DPI for the command line, which this run turned off.

[`seq_lib_controls.sv`](seq_lib_controls.sv) has a library, two levels of
subtypes, a subtype that still calls `init_sequence_library` and one without the
library macro. It registers the sequences `sa` with the base, `sb` with the
middle and `sc`, twice, with the last level:

| Step | Official release | Fix mode |
|---|---|---|
| Members of the base, the middle and the last level | `sa`; `sa`; `sa` | `sa`; `sa sb`; `sa sb sc` |
| Subtype that calls the method | `sa sd` | `sa sb sd` |
| Remove `sc` through one instance | nothing | gone from every instance, and from new ones |
| Remove it again | no warning | a warning |
| Remove `sb`, a type of the base, through one instance of the last level | nothing | gone from that instance only |
| Register `sc` again | not visible | visible in new instances |
| 120 draws of the two indices | all outside the list | none outside the list |
| Run in the modes `RAND`, `RANDC` and `USER` without a sequencer | fatal error | six members each |

The compatible-mode build printed the same lines as the official release.

The compatible-mode build serves as the reverted change. We also broke the three
fixes in 13 ways, such as leaving out the call of the base class, applying old
removals to new instances or keeping the constraint of the index that is not in
use. The output of the controls changed each time.

[The page of 0135](config-field.md#full-suite) has the full suite.

## Limits

- An instance applies a removal when it next uses its list. A subclass that
  reads the queue `sequences` directly can still see a removed type before that.
- A testbench that registers a type twice with a subtype to draw it more often
  now gets it once.
- We did not run a library with commercial simulators.
