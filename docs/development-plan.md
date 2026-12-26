# Kirima UVM development plan

[日本語](development-plan.ja.md) · [Motivation](../README.md) · [Work list](../TODO.md) · [Failure analysis](failures.md) · [Performance](performance.md)

## Goal and the two modes

Starting from Accellera UVM 2020.3.2, Kirima UVM builds a library in two modes
from the same source. The compatible mode is a drop-in replacement that makes
existing testbenches run faster. The fix mode checks behavior against
IEEE 1800.2-2020 and supports reports to the upstream project. We adopted this
two-mode plan on 21 December 2026.

| Mode | Aim | Reference for correct behavior | How to enable | Patches included |
|---|---|---|---|---|
| Compatible mode | Keep every observable behavior of the official release, including known defects, and only reduce run time | Output of the official release under the same conditions | Default (no macro) | Performance patches |
| Fix mode | Add behavior corrections that follow the standard to the compatible mode | Expectations derived from the clauses of the standard | `KIRIMA_UVM_FIX_ALL`, or `KIRIMA_UVM_FIX_<task>` per task (for example `KIRIMA_UVM_FIX_FLAGS`) | Performance and fix patches |

Because the compatible mode takes the official release itself as the
reference, it can progress even where readings of the standard differ. In the
fix mode we investigate questions that surfaced while writing tests by
comparing the clause, a reproducer and the implementation. C0 settled the
macro names: `KIRIMA_UVM_FIX_ALL`, and `KIRIMA_UVM_FIX_` followed by the CSV
task name with hyphens as underscores (`KIRIMA_UVM_FIX_FLAGS`,
`KIRIMA_UVM_FIX_MASK`, `KIRIMA_UVM_FIX_SEQ_API`).

For now we pin the [official archive and hashes](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/third_party/uvm.lock)
and maintain an ordered set of small patches here. Rebuild A from the official
release and B from a separate working copy with the patches applied. For each
patch record its kind, the clause or the operation it speeds up, test IDs,
compatibility impact, related upstream report and conditions for removal. When
an upstream update resolves a difference on A, rerun the controls and full
comparison before retiring the fix.

## Patch kinds and mode selection

Patches form one numbered sequence in the order of application. The header
states the kind, and a fix patch also names its macro.

| Kind | Behavior | How it is written | Modes |
|---|---|---|---|
| Performance patch | Same as the official release, including output, random results and execution order | Replaces official code | Both |
| Fix patch | Changed to follow the standard | Wraps the change in `` `ifdef KIRIMA_UVM_FIX_<task> `` and keeps the official code when the macro is undefined | Fix mode only |

- **Selecting the mode for comparison builds.** We keep the suite's runners and tests unchanged, so a run cannot add macros. Add a mode option to [`prepare_build.py`](../tools/prepare_build.py). In the fix mode it writes a settings file that defines the macros into the library, and the lock records the mode and the enabled macros.
- **Existing patches.** [0001](../patches/0001-field-op-flags.patch) and [0002](../patches/0002-field-write-mask.patch) are fix patches. Since C0 they keep the official code unless their macro is defined; [the patch guide](../patches/README.md#how-a-fix-patch-keeps-the-official-code) shows the form.
- **Keep line numbers.** Message macros embed `__FILE__` and `__LINE__`, and the output shows `file(line)`. For example, each `+UVM_CONFIG_DB_TRACE` line points to a fixed line of the implementation file, so adding one line before it changes the whole output. A patch keeps the number of lines in the range it replaces, or places new code in a separate file included from an existing line. Check automatically that the message macro lines in each patched file match the official release. Fix patches with `` `ifdef `` blocks follow the same rule. The change notice that the license requires also adds no line: it replaces a blank or comment-only line directly below the copyright notice.
- **Patches that touch the same code.** When a performance patch changes a function that a fix patch also changes, either speed up both branches of the `` `ifdef `` or leave both in the official form. For example, in `src/reg/uvm_reg_map.svh` the MASK, MAP and ENDIAN fixes may overlap with RAL performance work.

Check builds of both modes against these criteria each time a patch is added.

| Added patch | Compatible-mode build | Fix-mode build |
|---|---|---|
| Performance patch | Identical to the official release on every test, including the whole output | Identical to the fix mode before the patch on every test, including the whole output |
| Fix patch | Still identical to the official release on every test | The target tests now pass and the other verdicts and reasons are unchanged |

## Compatible mode

### What counts as identical

The compatible mode rejects a change if any output or random result differs,
even when the verdicts agree. We compare the following.

| Observation | What must match | Main check |
|---|---|---|
| Verdicts and reasons | Verdicts of all 2,829 tests and the reasons the runner records | `--identical` in [`compare_runs.py`](../tools/compare_runs.py) |
| Whole standard output | Message text, order, severity and time, printer tables and the final report summary | Whole-output comparison |
| Random results | Results of randomize with the same seed | Whole-output comparison with the default seed and seeds 1 and 73 |
| Execution order | The number of waits such as `#0` and the order in which waits resolve | Whole-output comparison and controls that record the order |
| Side effects | Config database access records and trace output, values of `get_inst_id` and instance counts | Targeted controls |
| Instance ID sequence | The number and order of all `uvm_object` constructions, including temporaries inside regions where the random state is restored. They appear as `@id` in printer output and as `COMP_<n>` for unnamed components | Probes (`get_inst_count()`) |
| Seed function calls | The number and order of `uvm_create_random_seed` calls per (name, type name). The same key returns a different seed on each call | Probes and whole-output comparison |
| Calls into user code | Count, order and arguments of calls to overridable virtual methods (`get_full_name`, `get_type_name`, `phase_started` and others), callbacks and report catchers | Derived classes that log hooks |
| Message line numbers | The `file(line)` shown in library messages | Automatic check of macro lines after patching and whole-output comparison |

The whole-output comparison normalizes only the library directory name and
temporary paths. The suite's [`full_output.py`](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/tools/full_output.py)
compares the output of two simulators with the same library and cannot select
another library. We will add a tool here that captures the output with a
substituted lock in the same way as [`run_with_uvm.py`](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/tools/run_with_uvm.py).
The suite stays unchanged.

**Random stability.** In SystemVerilog, the random number generator of an
object or process is seeded from the generator of the thread that creates it.
If library code running in a user's thread changes how many objects or
processes it creates, or how often it calls a random function, or the order
of these steps, the user's randomize results change even with the same seed.
One extra cache object can be enough. We keep not only these counts and their order but also the class of each
object, because simulators differ in which classes advance the random state on
`new` and by how much (kirimasim 0.7.0 once for every object; Verilator 5.054
only for classes with constraints or calls to `randomize()`, not for classes
that merely declare `rand` members or call `$urandom`). We therefore do not replace a temporary object with a
lighter class, and do not imitate a `new` with a dummy `$urandom`. The only
portable compensation is restoring the thread's random state with
`get_randstate` and `set_randstate` of `process`, which the official release
itself uses. It restores only the thread's random state, not instance IDs,
the seed function's state or scheduling, and it is no reason to remove a
`new` that the official release performs unprotected. Build caches from
non-class data such as associative arrays, queues, structs and strings, and
add no objects or random calls to the static initialization of `uvm_pkg`.

**Scheduling.** Keep, for each process, its sequence of blocking statements
(`#0`, `@`, `wait`, NBA waits), the order of event triggers and of writes to
awaited variables, and the number and creation order of forks. Removing forks,
merging waits or deferring objection propagation can change the order in
which user processes resume even at the same time, so the compatible mode
rejects them.

### How to speed things up

1. **Measure.** Profile representative testbenches and pick the operations with the largest share of the run time. Measure the simulation stage separately rather than the total time including compilation.
2. **Classify.** Separate functions whose output depends only on their inputs from operations with state or execution order. The two need different checks.
3. **Show functions equivalent with formal checks.** Place the official function next to the faster one and show that they produce the same output for every input.
   The official function is the reference, so no reference formula is needed and its defects are part of the expected behavior. A counterexample is an input where the faster version differs.
   - Extract both function bodies mechanically from the source. A hand-copied model cannot show that it matches the official code, as with the [old MASK formula](verification-guide.md#did-the-formal-checks-detect-the-errors-in-the-official-release).
   - Give the extracted function and the real one inside the library the same random inputs and compare the outputs in simulation. This confirms that extraction did not change the meaning.
   - Record any conditions reduced to make the problem solvable, such as buffer length. Check with both kirimasim-formal and kirimasim-formal-native.
   - Candidates are `pack_field_int` and `unpack_field_int` of the packer, the byte enable, address and byte order calculations of the register layer, and mirror prediction for each access policy.
4. **Check stateful and ordered operations with differential tests.** Examples are indexed config database and factory lookups, skipping string formatting for messages that are not printed, phase and objection waits and sequencer arbitration.
   Classes, strings and scheduling are involved, so these are not targets for formal checks.
   - Compare the whole output of the full suite with three seeds.
   - Generate random sequences of API calls, run them on both builds and compare return values and output. Examples are config database `set` and `get` with wildcards, and factory overrides and creation.
   - Check side effects that return values do not show with controls. For example, caching a lookup result and skipping `read` changes the access records and the `+UVM_CONFIG_DB_TRACE` output.
5. **Decide.** Accept a change when verdicts, reasons and the whole output are identical on every test and the run time drops beyond run-to-run variation. A single difference rejects it.
6. **Work with kirimasim.** Once we know where time is still spent, evaluate simulator changes such as native execution of frequent operations. Keep the portable path and check both paths against the same criteria.
   The library cannot make the official random-state save and restore or its temporary objects cheaper, so simulator cooperation is the main way to raise the limit of the compatible mode.
   Candidates are reusing a precompiled UVM package, saving and restoring the random state without building strings, deterministic per-function profiles, and native implementations of pure functions matched by a digest of their bodies.

Keep one candidate per patch and add them in the order below. Profiling may change what goes into each step.

| Order | Kind | Example candidates |
|---|---|---|
| 1 | Stateless early returns that give the official result when nothing is configured | Report verbosity, action and file resolution, empty factory overrides, empty checks for events and locks |
| 2 | Pure function replacements, checked for formal equivalence | Classifying and matching config database scope expressions, a table-driven `uvm_oneway_hash` |
| 3 | Stateful caches that need invalidation rules and differential tests | Factory lookup results per requested type, removing linear scans in config database `set` and indexing scopes, phase child traversal order |
| 4 | Simulator cooperation | The candidates in step 6 |

The candidates were investigated in the research report "Kirima UVM 互換モード 高速化作戦" of 21 December 2026 (static analysis of the 2020.3.1 source, not measured). The report is not in this repository, so C0 and C1 recheck every candidate against the 2020.3.2 source and measurements.

### Decisions to make first

These eight decisions affect which candidates are acceptable. We made them on
24 December 2026 with the breakdown from the [C1 loads](load.md).

1. **Calls to virtual methods count as observable.** Where an overridable method can reach user code, keep the number, order and arguments of its calls.
2. **Fast paths serve only what the library creates itself.** They apply to factories, registry wrappers, resources and report handlers that the library constructs from its own classes, marked where it constructs them. Virtual methods then reach only library code, so this does not conflict with 1. Anything unmarked, such as a derived class or a custom implementation, takes the official path.
3. **Direct writes to internal members outside the standard are out of scope.** The API and public members that IEEE 1800.2-2020 defines are in scope. If user code writes other members, such as the resource name table or the callback pools, we make no promise, and the patch concerned says so.
4. **The default defines and `UVM_NO_DPI` must be compared.** A patch that changes code under another define, such as `CONFIG_STRICT` or the regex cache, is also compared with that define. Until a runner with DPI is available, leave the code that uses DPI unchanged.
5. **Keep line numbers by keeping the number of lines in the replaced range.** As in 0001 and later patches, new code goes to `src/kirima/` and is included from an existing line. We do not use `` `line ``.
6. **Do not compensate by advancing the instance counter.** The temporary objects of the official release stay. Their cost is a matter for simulator cooperation.
7. **No simulator-specific branches in the library.**
8. **Only changes without any observable difference go into the compatible mode.** Anything that may differ goes into the fix mode or behind an explicit switch.

## Fix mode

1. **Resolve differences against the standard.** Correct places where a clear requirement and the official behavior disagree with fix patches. Document the clause, old and new behavior and the impact on users. Keep disputed readings open.
2. **Check one change at a time.** Reproduce the difference on the official release, then confirm that the fix patch makes the target pass and leaves the other verdicts and reasons unchanged. Also confirm that removing the patch restores the difference.
3. **Show the range of the difference with formal checks.** Model the decision rule and compare it with a reference formula that states the requirement independently. Also check, for every input, where the fix changes the answer (`ap_rule` and `ap_delta` in [M1 FLAGS](../checks/README.md)).
4. **Make each fix selectable.** Users can enable only the fixes they need, and the compatible mode is unaffected.

## What comes next

C0 to C4 of the compatible mode and M0 to M4 of the fix mode have delivered the
patches that we planned. The next step is to find out how well the library
serves real use. There are six stages. N stands for next, and no dates are set.

![Six stages without dates. N1 real testbenches leads to N2 more speed, N3 review by people leads to N4 reports upstream, N5 other simulators, N6 steady times. After N1 and N3 we decide whether to drop the label development version.](diagrams/next-steps.svg)

| Stage | What we do | Done when | Needs |
|---|---|---|---|
| [N1](#n1-try-real-testbenches) | Run public UVM testbenches with the official release and both modes | With at least three different ones the output of the compatible mode equals that of the official release, and each difference in the fix mode is traced to a fix | Public testbenches that work with the official release 2020.3.2 |
| [N2](#n2-speed-up-what-takes-time-in-practice) | Speed up what took time in N1, and find out why the fix mode is slower | The gain of each accepted change exceeds the variation, and the cause of the slower fix mode is known and either reduced or explained | The results of N1. The slower fix mode can be studied now |
| [N3](#n3-let-people-review-the-readings) | People compare the expectations of the tests, and clauses with several readings, with the standard | The fixes that users notice most and the 38 remaining failures that depend on a reading each have a decision and its clause | People who can read and judge the standard |
| [N4](#n4-report-upstream) | Report the fixes to Accellera with small examples | Each of the 125 fixes has a link to a report or a reason for not reporting it | The decisions of N3 |
| [N5](#n5-run-other-open-source-simulators) | Run both modes on iverilog-uvm and Xezim | At least one has results for the small test, the suite and the output comparison in the compatible mode, and the reason is recorded for one that does not work | Builds of the simulators, and comparison tools that support them |
| [N6](#n6-measure-on-a-machine-without-other-work) | Measure the times again | New medians and ranges replace those of the loads and the testbench | A machine without other work |

We start with N1. N3, N5 and N6 can run in parallel as soon as they have what
they need.

### N1 Try real testbenches

This stage shows whether a library that is both faithful to the standard and
faster helps in practice. So far we have tried only
[one small testbench](load.md#a-testbench-that-we-did-not-write) that we did not
write. There the compatible mode took as long as the official release, and the
fix mode took 5 to 6 percent longer.

A testbench has to meet these conditions:

- Its source is public, and measuring it and publishing the results is allowed.
- It works with the official release 2020.3.2 on Verilator or kirimasim and
  needs no paid verification IP.
- At least one uses the register model. At least one makes heavy use of
  [operations that became faster](speedups.md#will-it-help-my-testbench), such
  as settings, overrides, analysis ports or packing.

For each testbench:

1. Run it with the official release and record the output, the time and the peak
   memory.
2. Compare the whole output of the compatible mode with the official release for
   several seeds. If it differs, fix the cause before going on.
3. Run the fix mode. For each difference, name the fix and the change that the
   testbench needs.
4. Compare the times of the three libraries in alternating runs.

If no testbench meets the conditions, or a simulator does not support one, we
record the reason as well.

### N2 Speed up what takes time in practice

We chose the present speedups from loads that repeat one operation. The next
ones come from the operations that take the largest share of the time in the
testbenches of N1.

- Changes to the compatible mode follow
  [the same steps as before](#how-to-speed-things-up), which confirm the
  behavior of the official release.
- We do not know yet why the fix mode is slower. In the small testbench
  kirimasim executed only 1 percent more instructions but took 5 percent longer.
  Leaving out groups of fix macros will narrow this down to the patches that
  cause it.
- We do not accept a change whose gain is hidden by the variation.

### N3 Let people review the readings

AI derived and reviewed the expectations of the tests. Nobody has approved them
against the standard. A match with the tests alone therefore does not show that
the library follows the standard.

We begin with the expectations behind
[the fixes that an existing testbench is most likely to notice](fix-mode-changes.md).
After that come [the 61 failures that remain](fix-build.md#what-is-left-open) in
the fix mode, by reason:

| Reason for the failure | Tests | Next step |
|---|---:|---|
| The standard has more than one reading | 20 | People choose a reading and record why |
| The reading needs a decision, or the printed text cannot be implemented as it is | 11 | People decide, and ask Accellera if necessary |
| A printed declaration contradicts its description | 7 | Ask Accellera |
| The test needs a correction | 14 | Correct it in [the suite](https://github.com/kurochan001/kirimasim-uvm-tests) |
| A change would alter existing testbenches | 5 | Decide after N1 shows the impact |
| DPI or support by the simulator is missing | 4 | Run them again when kirimasim can |

### N4 Report upstream

The fix mode should also help to improve the official release. Of the 125 fixes
only [0002](../patches/0002-field-write-mask.patch) has a link to an upstream
report in its patch. On 26 December 2026 the GitHub issues of Accellera had
reports on the subjects of seven fixes:

| Upstream report | Subject | Reported by | Fix |
|---|---|---|---|
| [#43](https://github.com/accellera-official/uvm-core/issues/43) | A field write enables extra bytes | Our developer | [0002](../checks/mask.md) |
| [#42](https://github.com/accellera-official/uvm-core/issues/42) | Order of `pre_abort` when a run aborts | Our developer | [0003](../checks/abort.md) |
| [#44](https://github.com/accellera-official/uvm-core/issues/44) | Minimum capacity of a packer | Our developer | [0113](../checks/packer-capacity.md) |
| [#25](https://github.com/accellera-official/uvm-core/issues/25) | `uvm_push_sequencer` does not remove the request | Another user | [0063](../checks/push-sqr-done.md) |
| [#23](https://github.com/accellera-official/uvm-core/issues/23) | `flush` resets `set_check_type(0)` | Another user | [0096](../checks/flush-settings.md) |
| [#41](https://github.com/accellera-official/uvm-core/issues/41) | Setting for the check of port relationships. Overlaps in part | Another user | [0039](../checks/port-base.md) |
| [#15](https://github.com/accellera-official/uvm-core/issues/15) | Severity overrides that survive `reset_report_handler` | Another user | [0031](../checks/report-reset.md) |

Report #15 is closed on GitHub and tracked in the Mantis tracker of Accellera;
2020.3.2 does not solve it yet. The other six are open. The upstream project
values compatibility with earlier releases, so our reports will also describe
the impact on it.

1. Check whether GitHub or the Mantis tracker of Accellera has reports on the
   remaining fixes.
2. Write a small example that works without the suite. Give the clause number,
   the expected behavior and the official behavior in our own words.
3. Start with problems that stop the simulation or write wrong values. Send
   clauses with several readings as questions after N3.
4. Record the link under `Upstream:` in the patch.

If a new official release solves the problem, remove the fix after
[the controls and the full comparison](#comparison-and-acceptance-criteria).

### N5 Run other open-source simulators

So far both modes have run only on Verilator and kirimasim. Next we try
[iverilog-uvm](https://github.com/dsellerbrock/iverilog-uvm), a fork of Icarus
Verilog that supports UVM, and [Xezim](https://github.com/aionhw/xezim). In
[the record of the suite](https://github.com/kurochan001/kirimasim-uvm-tests/blob/8af47fc776af383b0223c50a863c46a0d72d7f95/README.md#current-results)
of December 17, 2026, the official release matched 2,249 of 2,826 tests on
iverilog-uvm and 2,244 on Xezim, counting the tests that match with both seeds,
1 and 73. Whether Kirima UVM works on them is not known.

1. Run [the small test](getting-started.md#3-run-a-small-test) in both modes.
2. Run the suite with the official release and both modes, with the same seeds.
   Check that the tests that match with the official release also match in both
   modes. In the compatible mode compare the whole output as well.
3. For each difference find out whether the library or the simulator causes it.

The suite has a runner for each of the two, but the comparison needs some
preparation:

- **Choosing the library.** The suite's
  [`run_with_uvm.py`](https://github.com/kurochan001/kirimasim-uvm-tests/blob/8af47fc776af383b0223c50a863c46a0d72d7f95/tools/run_with_uvm.py)
  supports iverilog-uvm but not Xezim.
- **Comparing the results.** [`compare_runs.py`](../tools/compare_runs.py)
  compares verdicts of kirimasim only, and
  [`full_output_uvm.py`](../tools/full_output_uvm.py) captures the whole output
  of kirimasim and Verilator only.

### N6 Measure on a machine without other work

This is what is left of C1 and C4. Other work ran on the machine during the
measurements so far, so differences of up to about 10 percent cannot be told
from the variation. We will measure the [loads](load.md) and the small testbench
again with the same commands and replace the tables.

### Commercial simulators are out of scope

This project does not run commercial simulators or compare with them. We do not
ask others to run them, and we do not accept results from them. That includes
results of third parties, bare verdicts and anonymized summaries. We do not use
such results for the expectations of tests or for decisions on patches.

This is an operating policy in line with
[kirimasim](https://github.com/kurochan001/kirimasim/blob/main/docs/FAQ.md#do-you-check-against-commercial-simulators)
and [kirimasim-uvm-tests](https://github.com/kurochan001/kirimasim-uvm-tests/blob/main/docs/faq.md#commercial-simulator-and-issue-reporting-policy).
It is no statement about what the license of any product permits.

You are free to try the library in your own environment. The patches contain no
code for a particular simulator, but whether it works on commercial simulators
is not known.

### When to drop the label "development version"

We decide this when all of the following hold:

- N1 is done, and every difference that it found in the compatible mode is
  fixed.
- The part of N3 on the fixes that users notice most is done.
- The pages in the archive say that
  [commercial simulators](#commercial-simulators-are-out-of-scope) have not been
  checked.

Dropping the label would not claim conformance to the whole standard. We will
keep stating what we checked together with the results.

We publish a new archive when the source of the library changes, with a higher
last number such as `2020.3.2-2`. Changes to the documents alone need no new
archive.

## Milestones

Dates remain open. Move on when the completion criteria are met. M0 is shared
by both modes. C0 comes first. After it, compatible-mode stages C1–C4 and
fix-mode stages M2–M4 proceed in parallel. Fix-mode investigations may continue
during C0, but new fix patches are written after C0 in the `` `ifdef `` form.

### Where we are

As of 26 December 2026 one task of these stages is open: times on a machine
without other work. [What comes next](#what-comes-next) describes the work after
them.

| Stage | State | Result |
|---|---|---|
| M0 Comparison setup | Done | The unpatched copy equals the official release in all 2,829 tests |
| C0 Two modes | Done | [Tools that find deliberate differences](../checks/compat.md) |
| C1 Baselines and targets | Done, except for times on a quiet machine | [Loads and eight targets](load.md) |
| C2 Faster functions | Done | [0118 to 0120 and 0127](../checks/fast-functions.md) |
| C3 Faster operations with state | Done | [0121 to 0126](../checks/fast-state.md) |
| C4 Evaluation of the compatible build | Done, except for times on a quiet machine | [Same output in every comparison](compatible-build.md) |
| M1 First fix | Done | [0001](../checks/README.md) |
| M2 Wrong behavior | Done | 0002 to 0008, 44 of 45 tests match |
| M3 API and features | Done | 0009 to 0117 and 0128 to 0135 |
| M4 Evaluation of the fix build | Done | [2,620 of 2,829 tests match](fix-build.md) |

### Compatible-mode stages

| Stage | Work | Completion criteria |
|---|---|---|
| C0 Mode selection and groundwork | Rewrite 0001 and 0002 in an `` `ifdef `` form that keeps line numbers. Add a mode option to `prepare_build.py`. Add a tool that captures and compares the whole output with another library. Recheck the relevant files in the 2020.3.2 source and build a ledger of every `new`, `fork` and random call in `src/` with the enclosing function, whether it lies inside a region where the random state is restored, and the class. Add probes that record the random state, instance count and wake-up order at fixed points | A build without macros is identical to the official release in verdicts, reasons and the whole output on all 2,829 tests. A fix-mode build has the same verdicts and reasons as 0001 + 0002 today (2,281 passes on the Linux release used in M1 and M2, 2,316 on the M0 baseline build). Three deliberately incompatible builds (one temporary object removed, one `#0` dropped, one `new` added outside a restored region) are each detected by the whole-output comparison or the probes |
| C1 Baseline and targets | Choose representative testbenches and measure the baseline time and memory. Add small workloads that vary the number of components, items, objection depth, config database and factory entries and messages. Select targets from the time breakdown and classify them as functions or stateful operations. Make the [decisions listed above](#decisions-to-make-first) | Each target has its share of time, its class and its checks. It is known whether fixed costs or costs proportional to counts dominate |
| C2 Faster functions | Start with the packer, then the register calculations | Each patch records the equivalence result with any reduced conditions, the extraction check and an identical whole output on every test |
| C3 Faster stateful operations | Investigate the config database and factory, reporting, then phases and sequences | The whole output is identical with three seeds. Differential tests and side-effect controls show no difference |
| C4 Compatible build evaluation | Summarize time and memory by workload and simulator. Also measure the fix mode | Another developer can reproduce the patch sequence and comparison. The checked and unchecked scope is documented. Decide on publication separately |

**C0 progress, 24 December 2026.** 0001 and 0002 now keep every line number
and the official code unless their macro is defined. On the M0 baseline build
the compatible-mode build matched the official release in verdicts and reasons
on all 2,829 tests, and the fix-mode build matched the earlier 0001 + 0002
(2,316 passes). The probe saw no difference in either mode on three seeds and
detected all three deliberately incompatible builds. The whole standard
output of the compatible-mode build matched the official release on all
2,517 tests that print output. C0 is complete. See
[the C0 checks](../checks/compat.md).

**C1 progress, 24 December 2026.** We made the
[eight decisions](#decisions-to-make-first) and added thirteen
[loads with a measurement tool](load.md). From measurements with UVM 2020.3.1
we chose [eight targets](load.md#targets) and classified them as functions or
stateful operations. The first are the functions `uvm_oneway_hash`,
`uvm_re_match` and the packer. Reporting moves back because no cost was
concentrated there. A repeated count with 2020.3.2 on 25 December
confirmed the targets.

**C2 progress, 25 December 2026.** Patches 0118 to 0120 speed up the three
functions. Both formal tools showed that the hash and the packer match the
official code, and the matching agreed for every short input and eight million
long pairs. The whole output of the full suite is identical in both modes. See
[the checks and measurements](../checks/fast-functions.md).

**C3 progress, 25 December 2026.** Patches 0121 to 0126 speed up ports,
sequencers, callbacks, phases, sets of the config database and overrides of the
factory, which are targets 4 to 8. The whole output is identical in both modes
with three seeds, and controls and random API calls show no difference. See [the
checks and measurements](../checks/fast-state.md). Patch 0127 extends the
packing of C2 to arrays and strings. All eight targets are done. [The
results](load.md#results-of-the-patches) include a second simulator and a
testbench that we did not write.

**C4 progress, 25 December 2026.**
[The evaluation of the compatible build](compatible-build.md) of 0001 to 0127
gives the commands, the comparisons, the times on both simulators and what is
unchecked. [Another page](simulator-costs.md) compares two releases of kirimasim
with both libraries. Times on a steady host are left.

### Fix-mode stages

Start reviewing interpretations and execution conditions alongside M0.

| Stage | Work | Completion criteria |
|---|---|---|
| M0 Comparison setup | Repeat A using the [measurement procedure](failures.md). Run B without patches and compare each test. | The unpatched library for B has the official hash. The 2,829 IDs and inputs match. No unexplained differences in verdicts or diagnostics remain between A and B. Record any drift from the historical run. |
| M1 First change | Reproduce the single `FLAGS` failure on A and change the predicate on B. | The target matches. Verify a call with no operation bits, a valid single flag, another invalid pair and reuse. Removing the patch restores the difference. The full comparison has no regressions. |
| M2 Behavior | Investigate 45 P1 cases. Start with `MASK` and `ABORT`, then separate `FIFO`, `MAP`, `ENDIAN`, `EXCLUDE` and `VIRTUAL`. | Each test across the seven tasks has a change result or reason for deferral. Controls verify observable outcomes such as DUT state, bus activity, mirrors and callback order. |
| M3 APIs and features | Investigate 262 P2 cases, starting with 27 API cases, then 38 remaining build cases and 197 functional cases. | Track runtime differences exposed after compilation. Record compatibility with existing calls and examples following the standard. Give each ID a conclusion or next discriminating experiment. |
| M4 Development build evaluation | Rerun the full set, including the 73 parallel review cases (R). Document clause coverage, gaps and known limitations. | Another developer can reproduce the patch sequence and comparison. Each change has a rationale and controls. Unsupported cases, open questions and regressions are individually visible. Decide on publication separately. |

![Comparison plan. Run the same tests on the official release A and a separate copy B. Check verdicts and diagnostics before and after a single change to B.](diagrams/comparison.svg)

Fix patches written after C0 (from M2 on) use the `` `ifdef `` form from the
start. At every stage, confirm that the compatible-mode build stays identical
to the official release.

**M0 result, 21 December 2026.** The unpatched B had the official hash. Its
verdicts and reasons matched A on all 2,829 tests. A also matched the
20 December run, and the rebuilt CSV was identical. The reasons compared are
the first differences recorded by the runner. We used the same machine and
kirimasim executable as before, so reproducibility in another environment is
untested. See [how to compare a modified build](failures.md#comparing-a-modified-build).

In M2 the ledger cites `src/reg/uvm_reg_map.svh` for all 30 cases in `MASK`,
`MAP` and `ENDIAN`. Their patches may affect one another, so apply them in a
set order and rerun all three tasks after each one.

[The M2 MASK comparison](../checks/mask.md) confirmed one fix after adding 0002 to 0001. All 17 MAP and 12 ENDIAN verdicts were unchanged. [0007](../checks/map.md) then fixed all 17 MAP tests and left the MASK and ENDIAN verdicts unchanged, and [0008](../checks/endian.md) fixed all 12 ENDIAN tests and left the MASK and MAP verdicts unchanged.

M3 began with the 27 API cases. [0009](../checks/seq-api.md) and
[0010](../checks/hdl-api.md) add the missing accessors. kirimasim cannot
elaborate the sequence library, so the SEQ-API tests were checked with
Verilator, and one HDL-API test waited for 0109, which decided READ I032. Of
the build cases, [0011](../checks/active-policy.md) and
[0012](../checks/decls.md) fixed the 15 cases that only need declarations of
the standard. [0013](../checks/abstract.md) to
[0017](../checks/predictor-name.md) fixed 12 more: two classes abstract where
the standard does not make them so, the type argument of `uvm_unpack_enum`,
the default of `uvm_sqr_if_base`, four missing `type_id`s and predictors of
unregistered bus types. The other 11 build cases wait for a decision, since a
change would break code written for the official release or depends on how a
clause is read. In the RECORD task, [0018](../checks/root-name.md) to
[0020](../checks/copier-name.md) fixed three cases: printers name the first
object by its full name by default, leave out radix strings when the radix
setting is disabled, and a copier constructed without a name is unnamed.
[0021](../checks/cb-delete.md) to [0025](../checks/pack-size.md) fixed seven
more: deleting a callback from an object without callbacks, a comparer
message limit of 0, printing below the maximum depth, unpacking fields with
`UVM_PACK`, and the size limits of the packer. [0026](../checks/record-int.md)
to [0028](../checks/link-freed.md) fixed eleven more: the recorder method of
`` `uvm_record_int ``, the shallow recursion policy of all four policies, and
links to freed recorders and streams. The eleven RECORD cases that remain
wait for decisions. In the CORE task, [0029](../checks/queue-empty.md) to
[0033](../checks/heartbeat.md) fixed 13 cases: popping an empty queue, the
state checks of field operations, resetting the pair settings of report
handlers, the list of objectors after a drop, and restarting heartbeats and
the components they count. [0034](../checks/time-name.md) to
[0038](../checks/stream-warn.md) fixed 14 more: the default name of
`uvm_time`, the default verbosity of the package report functions, the active
state of transactions, factory lookups by name, and warnings from
uninitialized streams. [0039](../checks/port-base.md) to
[0046](../checks/cb-next.md) fixed 16 more: the type names, connection
checks and default index of ports, the lookups and the precedence of the
resource pool, freeing a component stream, FIFO peeks, the radix of real
fields, the list of domains, and the callback iterator after the last
callback. [0047](../checks/abstract-parent.md),
[0048](../checks/phase-ready-limit.md), [0050](../checks/phase-find.md) and
[0051](../checks/phase-wait.md) fixed five more: creating an abstract
component without a parent, the default limit of `ready_to_end` iterations,
`find` on the node of the phase looked up, and waits with `UVM_EQ` and
`UVM_NE` for `UVM_PHASE_UNINITIALIZED`. [0049](../checks/root-guard.md)
moves the error check of the root to its own `end_of_elaboration_phase`; the
two L066 tests then print their expected lines, but the suite does not
declare the errors they inject. [0052](../checks/objection-totals.md) to
[0055](../checks/phase-rte-threads.md) fixed five more: the totals of
intermediate objects in propagation mode 0, recording the transaction when it
begins, the backward path through nested passthrough initiator sockets, and
threads spawned in `phase_ready_to_end`. In the SEQ task,
[0056](../checks/start-item-error.md) to
[0058](../checks/finish-item-calls.md) fixed ten cases: the severity of the
argument checks of `start_item`, the argument checks of `finish_item`, and
the sequence methods that `finish_item` calls with the transaction id of the
item. [0059](../checks/kill-post-hooks.md) to
[0067](../checks/try-next-reset.md) fixed 14 more: the post hooks of killed
sequences, the default of the response queue error reports, the automatic
objection of stopped sequences, the request FIFO of the push sequencer, user
arbitration with one sequence, the calculated depth, the reports of an item
that are not enabled, and `try_next_item` after the selected sequence ends.
[0061](../checks/response-depth-check.md) adds the depth check of the
response queue; the two L041 tests then print their expected lines, but the
suite does not declare the error they expect.
In the RAL task, [0068](../checks/mem-location-offset.md) to
[0079](../checks/hdl-default-inherit.md) fixed 32 cases: the offset of memory
locations, finding fields and the maps of sub-blocks by name, the value that
`set_coverage` returns, access rights in a map without the memory, the names and
the walk exclusion of the memory sequences, value indices of register items, the
bytes that `bus2reg` of the TLM adapter converts, the width and the regions of
virtual registers, and inherited HDL defaults.
[0080](../checks/reg-hook-order.md) to [0088](../checks/predictor-target.md)
fixed 17 more: the order of register and field hooks, address maps that hooks
change, the order of the post hooks of memories and virtual fields, the coverage
samples of memories, inherited backdoors, the mirror after a backdoor read, the
encoding of user backdoors, and the register that `pre_predict` selects.
[0089](../checks/mem-bus-kind.md) to [0093](../checks/field-byte-lanes.md) fixed
15 more: the kind of the operations of a burst, the bits that an operation
transfers, the byte enables of wide registers in the predictor, the allocation
mode and locality of the memory manager, and fields with their own bytes on the
bus. The other three RAL cases are deferred with their reasons in the
[TODO](../TODO.md).
[0094](../checks/event-waiters.md) to [0100](../checks/core-service-base.md)
fixed 17 cases of CORE, RECORD, DPI and BUILD: processes that wait on a reset
event, `+` in patterns without DPI, the settings that `flush` restores, the
columns of tree and line printers, the operations of the automatic
configuration, new names for components, and core services with only the methods
of the standard. We took the decisions that some of them were waiting for in
favor of the standard, and kept what the library itself relies on.
[0101](../checks/record-counts.md) to [0110](../checks/payload-setters.md) fixed
17 cases of READ, TEXT and HDL-API: the number of streams and recorders, two
names that the standard prints, disabled callbacks of events, the access of a
memory in one address map, the first offset after a memory region, failed words
of a wide register, the limit on `wait_for_relevant`, what the register
sequences skip, the default design abstractions of ancestor blocks, and the
setters of an unpacked payload. They follow the reading that the text of the
standard supports. Fixes that would cost another test its match are left out, as
the acceptance criteria require.
[0111](../checks/none-verbosity.md) to [0117](../checks/event-pool-defaults.md)
fixed 15 more cases of READ, PACK, SEQ and CORE: reports with the verbosity
`UVM_NONE`, the root of a sequence without a parent, the number of bits in a
packer, removing the frontdoor of a register, the schedule that `find` searches,
the order in which locks are granted, and the events of every event pool.
[TODO](../TODO.md) gives the reason for each group that keeps the official
reading.

**Cases beyond the index, 25 December 2026.** The index holds the failures on
kirimasim. Patches 0128 to 0135 fix 15 more cases that only Verilator or the
runners with DPI show: [sequence libraries](../checks/seq-lib.md),
[two messages about settings](../checks/setting-reports.md),
[HDL paths](../checks/hdl-paths.md),
[the simplified notation](../checks/glob-literal.md) and
[expressions as field names](../checks/config-field.md).
[`compare_source.py`](../tools/compare_source.py) now checks that a fix patch
leaves the preprocessed source of the compatible build as it was.

**M4 progress, 25 December 2026.**
[The evaluation of the fix build](fix-build.md) of 0001 to 0135 gives the
commands, the results by clause and by task, the reasons for the 61 failures
that are left, the runs on a second simulator and the limits. On 26 December
2026 the owner approved publication of both modes. [One archive](../release/README.md)
holds both.

**Recheck on the baseline build, 24 December 2026.** M1 and M2 compared the
full suite on the Linux release, which is 123 commits older than the M0
baseline build and leaves 36 more tests unsupported. Those 36 tests had not
been checked for regressions. We therefore also ran 0001 and 0001 + 0002 on
all 2,829 tests with the macOS arm64 baseline build of M0 (executable SHA-256
starting with `fccb8b97`). 0001 changed only `FLAGS` from the official release,
and 0002 changed only `MASK` from 0001. The other 2,828 tests kept their
verdicts and reasons in both steps. Matches went from 2,314 to 2,315 and
2,316, and 134 tests stayed unsupported.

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

These conditions apply to both modes. The criteria for each mode follow the
table in [Patch kinds and mode selection](#patch-kinds-and-mode-selection).

- **Independent evaluation.** Use the [suite runner](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/tools/run_kirimasim.py) unchanged for A. It checks the official library hash when writing JSON, so run B with the same runner through the suite's [`run_with_uvm.py`](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/tools/run_with_uvm.py) and a separate lock file. [`prepare_build.py`](../tools/prepare_build.py) creates B and records in that lock a version name different from A, the `content_sha256` and file count of B, and the applied patches with their hashes. Compare the results with [`compare_runs.py`](../tools/compare_runs.py). Keep the external suite's runners, lock and expectations intact.
- **Separate DPI procedure.** `run_with_uvm.py` supports the standard kirimasim, iverilog and Verilator runners, not the suite's dedicated DPI runners. Prepare a way to run B with DPI enabled before investigating the `DPI` task.
- **Matched conditions.** Hold test IDs, inputs, judging rules, simulator, options, seed, DPI and timeout constant between A and B. Record runner, library and binary fingerprints. Separate the default seed from seeds 1 and 73 and keep DPI variants distinct.
- **Multiple environments.** Run the full suite on kirimasim. Compare eligible two-state targets and controls on Verilator 5.054. Test four-state and DPI-dependent cases separately in capable environments. Identify untested conditions.
- **Per-test transitions.** In the fix mode, reject missing inputs, a match turning into a failure or unsupported result, new internal errors and rejections for the wrong reason. Track failures that become unsupported or fail differently. Report known differences as observed. Count only failures that now meet expectations as fixes. In the compatible mode, accept no change at all.
- **Performance changes.** Accept a speedup only when repeated runs show a gain beyond run-to-run variation. Investigate regressions and report trade-offs using the [measurement procedure](performance.md#measurement-plan).

## When to defer a decision

Defer a decision in the fix mode in the following cases. The compatible mode
takes the official behavior as its reference and is not held up by them.

- For **67 interpretation cases**, use `PACK`, `READ` and `TEXT` to record competing readings, clauses, discriminating cases and compatibility effects. Keep the `ai` status until a person checks the wording. Record test concerns separately.
- For **six DPI or documented deviation cases**, check supported configurations and upstream choices. Document conditions that explain a difference. Review the impact of any proposed default change.
- For **suspected simulator behavior**, reduce the case to a small example without UVM. Track the 134 unsupported cases separately and rerun A and B as support becomes available.

## Maintenance and publication

After M2 and C2, review the effort to reapply patches on upstream updates,
dependencies between changes, the readability cost of `` `ifdef `` blocks and
effects on existing users. Decide whether to keep patches or maintain an
imported source tree.

The [project license](../LICENSE) covers our contributions. Patches live in
[`patches/`](../patches/README.md). The lines they contain from the official
release stay under its license, `Apache-2.0` without the LLVM exception. This
repository is public, so before pushing each patch, check that the official
license files are included and that modified files are identified. The archive
of the modified library keeps the official license files and notices.
[Its tool](../release/BUILD.md) checks the notice in each changed file and that
the patches are those of this repository.

Report the tested edition, clauses and gaps. A pass rate alone cannot establish
conformance to the whole standard. Likewise, compatible-mode results show that
the output was identical for the tests and seeds checked, not for every
testbench.
