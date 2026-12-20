# Kirima UVM development plan

[日本語](development-plan.ja.md) · [Motivation](../README.md) · [Work list](../TODO.md) · [Failure analysis](failures.md) · [Performance](performance.md)

## Goal and approach

We will investigate questions that surfaced while writing tests by comparing
the clause, a reproducer and the implementation. Starting from Accellera UVM
2020.3.2, we aim to follow IEEE 1800.2-2020 more closely and reduce the time
it takes to run existing testbenches. Our first development
build should demonstrate one change from the official release and a reproducible
comparison showing its effect.

The proposed first approach pins the [official archive and hashes](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/third_party/uvm.lock)
and maintains an ordered set of small patches here. Rebuild A from the official
release and B from a separate working copy with the patches applied. For each
patch record the clause, test IDs, compatibility impact, related upstream report
and conditions for removal. When an upstream update resolves a difference on A,
rerun the controls and full comparison before retiring the patch.

## Compatibility and performance

1. **Preserve existing uses.** Exercise public APIs, macros and representative testbenches unchanged. Record any reliance on Accellera extensions separately.
2. **Resolve differences against the standard.** When compatibility and a clear requirement conflict, document the clause, old and new behavior and any migration steps. Keep disputed readings open.
3. **Optimize one operation at a time.** Profile the workload and replace the costly part in portable SystemVerilog. Keep behavior corrections and performance changes in separate patches so each effect can be measured independently.
4. **Compare across simulators.** Measure the same workload before and after each optimization on kirimasim and, where supported, a second simulator. Report the change within each simulator and note any slowdowns.
5. **Explore joint optimization with kirimasim.** Once we know where time is still spent, evaluate simulator changes such as native execution of frequent operations. Keep the portable path and compare both paths with the same tests.

## Milestones

Dates remain open. Move on when the completion criteria are met. Start reviewing
interpretations and execution conditions alongside M0.

| Stage | Work | Completion criteria |
|---|---|---|
| M0 Comparison setup | Repeat A using the [measurement procedure](failures.md). Run B without patches and compare each test. | The unpatched library for B has the official hash. The 2,829 IDs and inputs match. No unexplained differences in verdicts or diagnostics remain between A and B. Record any drift from the historical run. |
| M1 First change | Reproduce the single `FLAGS` failure on A and change the predicate on B. | The target matches. Verify a call with no operation bits, a valid single flag, another invalid pair and reuse. Removing the patch restores the difference. The full comparison has no regressions. |
| M2 Behavior | Investigate 45 P1 cases. Start with `MASK` and `ABORT`, then separate `FIFO`, `MAP`, `ENDIAN`, `EXCLUDE` and `VIRTUAL`. | Each test across the seven tasks has a change result or reason for deferral. Controls verify observable outcomes such as DUT state, bus activity, mirrors and callback order. |
| M3 APIs and features | Investigate 262 P2 cases, starting with 27 API cases, then 38 remaining build cases and 197 functional cases. | Track runtime differences exposed after compilation. Record compatibility with existing calls and examples following the standard. Give each ID a conclusion or next discriminating experiment. |
| M4 Development build evaluation | Rerun the full set, including the 73 parallel review cases (R). Document clause coverage, gaps and known limitations. | Another developer can reproduce the patch sequence and comparison. Each change has a rationale and controls. Unsupported cases, open questions and regressions are individually visible. Decide on publication separately. |

**M0 result, 21 December 2026.** The unpatched B had the official hash. Its
verdicts and reasons matched A on all 2,829 tests. A also matched the
20 December run, and the rebuilt CSV was identical. The reasons compared are
the first differences recorded by the runner. We used the same machine and
kirimasim executable as before, so reproducibility in another environment is
untested. See [how to compare a modified build](failures.md#comparing-a-modified-build).

In M2 the ledger cites `src/reg/uvm_reg_map.svh` for all 30 cases in `MASK`,
`MAP` and `ENDIAN`. Their patches may affect one another, so apply them in a
set order and rerun all three tasks after each one.

[The M2 MASK comparison](../checks/mask.md) confirmed one fix after adding 0002 to 0001. All 17 MAP and 12 ENDIAN verdicts were unchanged and remain open.

### Performance work alongside M0–M4

- **M0–M1.** Record baseline timings alongside the correctness checks. Keep `FLAGS` as the first behavior change. The [packer experiment](performance.md) is a separate investigation.
- **M2–M3.** Profile representative testbenches and select the next operation by its share of elapsed time. Compare builds that differ only by the optimization, with the same behavior fixes in both. Recheck the full suite and the affected controls.
- **M4.** Publish measurements by workload and simulator with the development build evaluation. Distinguish portable gains, kirimasim-specific gains and unmeasured cases. Include timing variation and memory costs.

### What M1 should show

The 5.7.2.2 tests expect `uvm_field_op::set` to report an error when reserved
bits select multiple operations. The [official run](failures.md#eight-cases-rerun)
detected COPY + COMPARE but missed PACK + UNPACK. Both pairs set two bits.

![PACK and UNPACK set bits 8 and 10. COPY and COMPARE set bits 0 and 2. Only the second pair increased the error count.](diagrams/flags.svg)

**Cause.** In 2020.3.2, `set` tests `flag_check & !$onehot(flag_check)`.
The figure shows the low 11 bits of `flag_check` and omits `UVM_SET` at bit 11.
For both pairs, the one-bit result of `!$onehot(flag_check)` is 1. The bitwise
AND keeps only bit 0, so only combinations that include `UVM_COPY` (bit 0)
trigger the error. Release 2020.3.1 counted the matching operations and
[reported PACK + UNPACK as well](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/docs/uvm-findings.md).

**Avoiding an overcorrection.** Clause 5.7.2.2 makes it an error to match more
than one operation. `uvm_component::apply_config_settings` passes
`UVM_CHECK_FIELDS`, which has no operation bits, to `set`. Testing only
`!$onehot(flag_check)` would also reject this valid call.

| Pair | Error count on A | Required on B | Reuse after `flush()` on A, to preserve on B |
|---|---|---|---|
| PACK + UNPACK | Unchanged | Increases | `UVM_RECORD` returned the expected name and type |
| COPY + COMPARE | Increased | Increases | `UVM_SET` returned the expected name and type |

The [CSV entry for FLAGS](failures.md#reading-the-csv) tracks the first pair.
Keep the passing second pair in the comparison to catch a regression.

1. Record error count increments and reuse after `flush()` in the two existing tests. Distinguish single operations, no operation bits (`UVM_CHECK_FIELDS`) and pairs with and without the low bit. Derive expectations for additional controls from the clause first.
2. Change only the predicate. Confirm that the error count stays the same for zero or one operation bit and rises for two or more. Check that adding other bits does not change the result. Unknown values do not apply because `uvm_field_flag_t` is a two-state `bit` type.
3. Try the pair and controls on a second simulator. Record the full comparison and a run with the patch removed. Investigate unexpected changes before stacking another patch, including tests that still fail but for a different reason.

**Preliminary check, 21 December 2026.** In a temporary copy we changed the
predicate to `flag_check && !$onehot(flag_check)`. We compared 48 tests on
kirimasim 0.7.0, covering those that use `uvm_field_op` and the eight
representative cases. The only difference from A was that the `FLAGS` case now
matched. Both pairs in the table also matched on Verilator 5.054. With
`!$onehot(flag_check)` alone, `FLAGS` still matched, but extra errors stopped
the representative `MASK` and `FIFO` cases early. Both already failed on A, so
the number of matches alone would hide the problem. The [first patch](../patches/README.md) and [targeted results](../checks/README.md)
are now available. The [full comparison](../checks/README.md#full-suite) on 21 December 2026
completed M1. Only FLAGS changed from fail to pass. The other 2,828 outcomes
and recorded reasons were identical, including 170 unsupported tests.

## Comparison and acceptance criteria

- **Independent evaluation.** Use the [suite runner](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/tools/run_kirimasim.py) unchanged for A. It checks the official library hash when writing JSON, so run B with the same runner through the suite's [`run_with_uvm.py`](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/tools/run_with_uvm.py) and a separate lock file. [`prepare_build.py`](../tools/prepare_build.py) creates B and records in that lock a version name different from A, the `content_sha256` and file count of B, and the applied patches with their hashes. Compare the results with [`compare_runs.py`](../tools/compare_runs.py). Keep the external suite's runners, lock and expectations intact.
- **Separate DPI procedure.** `run_with_uvm.py` supports the standard kirimasim, iverilog and Verilator runners, not the suite's dedicated DPI runners. Prepare a way to run B with DPI enabled before investigating the `DPI` task.
- **Matched conditions.** Hold test IDs, inputs, judging rules, simulator, options, seed, DPI and timeout constant between A and B. Record runner, library and binary fingerprints. Separate the default seed from seeds 1 and 73 and keep DPI variants distinct.
- **Multiple environments.** Run the full suite on kirimasim. Compare eligible two-state targets and controls on Verilator 5.054. Test four-state and DPI-dependent cases separately in capable environments. Identify untested conditions.
- **Per-test transitions.** Reject missing inputs, a match turning into a failure or unsupported result, new internal errors and rejections for the wrong reason. Track failures that become unsupported or fail differently. Report known differences as observed. Count only failures that now meet expectations as fixes.
- **Performance changes.** Check that the same work completes with the same observable results, including diagnostics, callback order and simulation time where specified. Accept a speedup only when repeated runs show a gain beyond run-to-run variation. Investigate regressions and report trade-offs using the [measurement procedure](performance.md#measurement-plan).

## When to defer a decision

- For **67 interpretation cases**, use `PACK`, `READ` and `TEXT` to record competing readings, clauses, discriminating cases and compatibility effects. Keep the `ai` status until a person checks the wording. Record test concerns separately.
- For **six DPI or documented deviation cases**, check supported configurations and upstream choices. Document conditions that explain a difference. Review the impact of any proposed default change.
- For **suspected simulator behavior**, reduce the case to a small example without UVM. Track the 134 unsupported cases separately and rerun A and B as support becomes available.

## Maintenance and publication

After M2, review the effort to reapply patches on upstream updates, dependencies
between changes and effects on existing users. Decide whether to keep patches
or maintain an imported source tree.

The [project license](../LICENSE) covers our contributions. Patches live in
[`patches/`](../patches/README.md). The lines they contain from the official
release stay under its license, `Apache-2.0` without the LLVM exception. This
repository is public, so before pushing each patch, check that the official
license files are included and that modified files are identified. Decide
separately whether to distribute a modified library.

Report the tested edition, clauses and gaps. A pass rate alone cannot establish
conformance to the whole standard.
