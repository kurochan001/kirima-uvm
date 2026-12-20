# Kirima UVM work list

[日本語](TODO.ja.md) · [Development plan](docs/development-plan.md) · [Failure analysis](docs/failures.md) · [Case index](docs/failures.csv)

**The next step is to verify the M0 comparison setup.** Run the same tests on the
official release and an unmodified copy, then check agreement test by test.
The [development plan](docs/development-plan.md#milestones) gives the completion criteria.

![M0 checks the inputs. M1, M2 and M3 investigate 1, 45 and 262 cases respectively. The M4 rerun includes 73 cases reviewed in parallel from M0.](docs/diagrams/roadmap.svg)

## First steps

- [x] Match the existing official release run to the cause ledger and route 381 failures.
- [x] Reproduce the `FLAGS` [PACK + UNPACK failure](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/tests/u05/test_field_op_rejects_combined_pack_unpack_flags.sv) and [COPY + COMPARE control](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/tests/u05/test_field_op_rejects_combined_copy_compare_flags.sv) on the official release with the default seed and seeds 1 and 73.
- [ ] In M0, repeat the official run and verify that an unmodified comparison build agrees test by test. Run that build through the [suite's `run_with_uvm.py`](docs/development-plan.md#comparison-and-acceptance-criteria).
- [ ] Check expectations against 5.7.2.2 and select additional controls. Include `UVM_CHECK_FIELDS`, which has no operation bits and must not increment the error count.
- [x] Decide [where patches live and how to state the license](patches/README.md) of the official release lines they contain.
- [ ] Before pushing the first patch, add the official `LICENSE.txt` and `NOTICE.txt` to `patches/`. Check the patch description and the notices in modified files.
- [ ] Change only the check in `uvm_field_op::set`. Confirm that both pairs increment the error count and that the two tests still accept `UVM_RECORD` and `UVM_SET` respectively after `flush()`.
- [ ] Save the full comparison and results for controls on a second simulator. Meet the M1 criteria before starting `MASK`.

## Performance work

Track these experiments separately from the 381 cases in the index.
Use the [measurement plan](docs/performance.md#measurement-plan) for comparisons.

- [x] Try 32-bit packing and unpacking on a temporary copy. Record the [preliminary results](docs/performance.md) and check the packed representation at all 32 offsets.
- [ ] Make the packer experiment reproducible with a versioned workload, patch, commands and output checks. Add mixed widths and capacity boundaries.
- [ ] Profile a representative testbench. Record build and simulation times, total wall time and peak resident memory. Use the profile to choose the next optimization.
- [ ] Compare the portable change on kirimasim and a second simulator. Rerun the full suite on kirimasim with the same behavior fixes on both sides.
- [ ] Investigate any remaining simulator costs with kirimasim. Measure library-only, simulator-only and combined changes against the same baseline.

## Priorities and investigations

One CSV row represents one test case. Cases with the same classification and
notes form a group. A `task` collects cases to investigate together. For example,
the 12 cases in the `FIFO` task share one note group.

| Stage | Priority | Tasks | Cases | Note groups | What to check first |
|---|---|---:|---:|---:|---|
| M1 | P0 | 1 | 1 | 1 | [Combined flags](docs/development-plan.md#what-m1-should-show) and controls |
| M2 | P1 | 7 | 45 | 10 | Unintended writes and differences in execution order |
| M3 | P2 | 7 | 262 | 146 | API differences and behavior after compilation |
| Parallel from M0 | R | 5 | 73 | 50 | 67 interpretation cases, 3 DPI cases and 3 documented deviations |
| Total | | 20 | 381 | 207 | All investigations are open |

### Checks by task

| Priority | CSV task | Cases | Note groups | Investigation and evidence to collect |
|---|---|---:|---:|---|
| P0 | `FLAGS` | 1 | 1 | Test a minimal change to the 5.7.2.2 combined flag check. Verify error counts and object reuse. |
| P1 | `MASK` | 1 | 1 | Protect the unmodeled byte. Check the write mask, DUT value and mirror independently. |
| P1 | `ABORT` | 1 | 1 | Trace child, parent, callback and final state under F.7.3.2. Count notifications. |
| P1 | `FIFO` | 12 | 1 | Exercise a newly constructed `uvm_reg_fifo`. Check for duplicate registration when existing code calls `build()`. |
| P1 | `MAP` | 17 | 2 | Check the return value and address array of `get_physical_addresses` for nested maps, nonzero indices and word addressing. |
| P1 | `ENDIAN` | 12 | 3 | Compare 48/64-bit split register and memory transfers in both byte orders. Check each beat's order, address and data. |
| P1 | `EXCLUDE` | 1 | 1 | Compare standalone and combined sequences under E.3.3 block exclusions. Count both register and memory accesses. |
| P1 | `VIRTUAL` | 1 | 1 | Require rejection of direct construction for the E.8.1 reason and successful use of a concrete subclass. |
| P2 | `SEQ-API` | 14 | 1 | Verify `uvm_sequence_library` selection, random count bounds and executed count through the specified API and behavior. |
| P2 | `HDL-API` | 13 | 1 | Check named construction, `set_slices` and `get_slices` on `uvm_hdl_path_concat`. Test replacement, append and existing calls. |
| P2 | `BUILD` | 38 | 17 | Start with seven recording macro argument cases. Separate declaration, type and expansion issues and check output after the build. |
| P2 | `RAL` | 73 | 49 | Separate mirror prediction, FIFO updates, lookup and memory allocation. Record per-beat masks and allocation histories by seed. |
| P2 | `SEQ` | 28 | 13 | Trace the overrides called by `finish_item` and their transaction IDs. Distinguish concurrent requests. |
| P2 | `RECORD` | 32 | 21 | Separate recording, comparison and macro behavior. Check errors and side effects in six link cases involving freed recorders. |
| P2 | `CORE` | 64 | 44 | Split base classes, reporting, TLM and resources by clause. Reproduce the empty queue warnings on a four-state simulator. |
| R | `PACK` | 3 | 3 | Review whether B.6.3 includes bookkeeping in capacity. Record direct and byte-array restoration separately. |
| R | `DPI` | 3 | 2 | Compare one pattern and two command-line cases with and without DPI. Document the required facilities. |
| R | `DEVIATION` | 3 | 2 | Check documented deviations 2 and 3 for default map selection and configuration application. Assess compatibility. |
| R | `READ` | 53 | 34 | Pair competing readings with discriminating examples. Start with output arguments on failed `try_get` and `try_peek`. |
| R | `TEXT` | 11 | 9 | Compare conflicting declarations, prose and uses. Record which side follows the printed form. |
| | Total | 381 | 207 | One assignment per test |

## Working through a case

1. Filter the CSV by `task` and `group`. Pick a representative case and a passing control. Split cases that share a note if they have different causes.
2. Record the clause, rationale for the expectation, observation on the official release and evidence that would rule out alternative explanations. Leave decisions open where human review is needed.
3. Record an owner, test IDs, before and after results, compatibility impact, remaining differences and a decision for each change. Keep individual outcomes even if one change fixes multiple tests.
4. Keep the original CSV as a baseline. Track progress in separate comparisons. Route findings to a library change, standards review, test review, simulator reproducer or documented environment requirement.
