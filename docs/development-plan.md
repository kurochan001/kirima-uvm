# Kirima UVM development plan

[日本語](development-plan.ja.md) · [Motivation](../README.md) · [Work list](../TODO.md) · [Failure analysis](failures.md)

## Goal and approach

We will investigate questions that surfaced while writing tests by comparing
the clause, a reproducer and the implementation. Starting from Accellera UVM
2020.3.2, we aim to follow IEEE 1800.2-2020 more closely. Our first development
build should demonstrate one change from the official release and a reproducible
comparison showing its effect.

The proposed first approach pins the [official archive and hashes](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/third_party/uvm.lock)
and maintains an ordered set of small patches here. Rebuild A from the official
release and B from a separate working copy with the patches applied. For each
patch record the clause, test IDs, compatibility impact, related upstream report
and conditions for removal. When an upstream update resolves a difference on A,
rerun the controls and full comparison before retiring the patch.

## Milestones

Dates remain open. Move on when the completion criteria are met. Start reviewing
interpretations and execution conditions alongside M0.

| Stage | Work | Completion criteria |
|---|---|---|
| M0 Comparison setup | Repeat A using the [measurement procedure](failures.md). Run B without patches and compare each test. | The 2,829 IDs and inputs match. No unexplained differences in verdicts or diagnostics remain between A and B. Record any drift from the historical run. |
| M1 First change | Reproduce the single `FLAGS` failure on A and change the predicate on B. | The target matches. Verify a valid single flag, another invalid pair and reuse. Removing the patch restores the difference. The full comparison has no regressions. |
| M2 Behavior | Investigate 45 P1 cases. Start with `MASK` and `ABORT`, then separate `FIFO`, `MAP`, `ENDIAN`, `EXCLUDE` and `VIRTUAL`. | Each test across the seven tasks has a change result or reason for deferral. Controls verify observable outcomes such as DUT state, bus activity, mirrors and callback order. |
| M3 APIs and features | Investigate 262 P2 cases, starting with 27 API cases, then 38 remaining build cases and 197 functional cases. | Track runtime differences exposed after compilation. Record compatibility with existing calls and examples following the standard. Give each ID a conclusion or next discriminating experiment. |
| M4 Development build evaluation | Rerun the full set, including the 73 parallel review cases (R). Document clause coverage, gaps and known limitations. | Another developer can reproduce the patch sequence and comparison. Each change has a rationale and controls. Unsupported cases, open questions and regressions are individually visible. Decide on publication separately. |

### What M1 should show

The 5.7.2.2 test checks that `uvm_field_op::set` reports an error when reserved
bits specify multiple operations. A bitwise AND of the operation mask with a
one-bit negation result may leave the outcome dependent on the low bit alone.

1. Record error count increments and reuse after `flush()` in the two existing tests. Distinguish single operations, no reserved bits and pairs with and without the low bit. Derive expectations for additional controls from the clause first.
2. Change only the predicate. Examine operand width, unknown values and non-reserved bits for unintended changes.
3. Try the pair and controls on a second simulator. Record the full comparison and a run with the patch removed. Investigate unexpected changes before stacking another patch.

## Comparison and acceptance criteria

- **Independent evaluation.** The [suite runner](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/tools/run_kirimasim.py) checks the official library hash when writing JSON. Use it unchanged for A. Provide a comparison procedure here for B, verifying its patch list and resulting library hash separately. Keep the external suite's lock and expectations intact.
- **Matched conditions.** Hold test IDs, inputs, judging rules, simulator, options, seed, DPI and timeout constant between A and B. Record runner, library and binary fingerprints. Separate the default seed from seeds 1 and 73 and keep DPI variants distinct.
- **Multiple environments.** Run the full suite on kirimasim. Compare eligible two-state targets and controls on Verilator 5.054. Test four-state and DPI-dependent cases separately in capable environments. Identify untested conditions.
- **Per-test transitions.** Reject missing inputs, a match turning into a failure or unsupported result, new internal errors and rejections for the wrong reason. Track failures that become unsupported or fail differently. Report known differences as observed. Count only failures that now meet expectations as fixes.

## When to defer a decision

- For **67 interpretation cases**, use `PACK`, `READ` and `TEXT` to record competing readings, clauses, discriminating cases and compatibility effects. Keep the `ai` status until a person checks the wording. Record test concerns separately.
- For **six DPI or documented deviation cases**, check supported configurations and upstream choices. Document conditions that explain a difference. Review the impact of any proposed default change.
- For **suspected simulator behavior**, reduce the case to a small example without UVM. Track the 134 unsupported cases separately and rerun A and B as support becomes available.

## Maintenance and publication

After M2, review the effort to reapply patches on upstream updates, dependencies
between changes and effects on existing users. Decide whether to keep patches
or maintain an imported source tree. The [project license](../LICENSE) covers
our contributions. Before distributing patches or a modified library, review
the [upstream notices](../THIRD_PARTY_NOTICES.md), identify modified files and
decide what to ship. Report the tested edition, clauses and gaps. A pass rate
alone cannot establish conformance to the whole standard.
