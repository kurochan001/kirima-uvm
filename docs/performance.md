# Kirima UVM performance evaluation

[日本語](performance.ja.md) · [Development plan](development-plan.md) · [Work list](../TODO.md)

Our goal is to finish the same verification work in less time on existing
testbenches. We measure individual operations and complete testbenches
separately to see where users can expect shorter runs. Performance patches
apply to [both the compatible and fix modes](development-plan.md#goal-and-the-two-modes),
so they must keep the output, random results and execution order of the
official release.

## Preliminary 32-bit packer experiment

On 20 December 2026 we changed `uvm_packer::pack_field_int` and
`uvm_packer::unpack_field_int` in a temporary copy of
[Accellera UVM 2020.3.2](https://www.accellera.org/downloads/standards/uvm).
For 32-bit values, the prototype copied a whole slice in place of the
bit-by-bit loop. Other widths followed the original path.

![Median wall time including compilation. At 64 round trips the official and prototype times were 0.420 and 0.410 seconds. At 16,384 they were 3.015 and 0.567 seconds.](diagrams/packer-timing.svg)

Both workloads use the same scale. Shorter bars mean less time. One round
trip packs and unpacks a single 32-bit value. The ranges in parentheses
give the minimum and maximum of five runs.

| 32-bit round trips | Official median (range) | Prototype median (range) | Official time ÷ prototype time |
|---:|---:|---:|---:|
| 64 | 0.420 s (0.411–0.422) | 0.410 s (0.399–0.417) | 1.02× |
| 16,384 | 3.015 s (2.989–3.035) | 0.567 s (0.563–0.573) | 5.32× |

The ranges overlap at 64 round trips, so the evidence for a gain there is
inconclusive. **The 5.32× result applies only to the dedicated test with
16,384 round trips of 32-bit values.** The effect on a complete application
testbench is still unknown.

### Conditions and checks

- macOS arm64, [kirimasim 0.7.0](https://github.com/kurochan001/kirimasim/commit/1e4bf8f73a0c08eca301e146588d5ddc4b082501),
  VM, four-state, seed 0, `UVM_NO_DPI`. The official library and simulator
  match the [baseline fingerprints](failures.md#measurement-fingerprints).
- Each batch called `flush()`, packed 64 distinct 32-bit values and unpacked
  them in order. The short test ran one batch and the long test ran 256.
  Both versions recovered every value and reported 2,048 bits available
  after packing and zero after unpacking.
- After a four-batch warm-up for each version, we alternated the order of
  the two versions over five trials per condition. Times cover the entire
  process including compilation. We did not measure individual stages or
  memory use in this experiment.
- A separate check added 0 to 31 leading bits and three trailing bits. We
  compared the arrays from `get_packed_ints()` across versions and checked
  the recovered values at all 32 offsets. All comparisons matched.

The prototype patch and benchmark were temporary and are absent from this
repository. [Patch 0120](../checks/fast-functions.md) replaces the prototype. It
handles all sizes up to 64 bits, and its load, checks and results are in the
repository.

## Candidates for measurement

The [C1 loads](load.md) give the cost of single operations and a breakdown by
function, from which we chose [the order of work](load.md#targets). The table
lists the proposed change and the checks for each area.

| Area | Proposed change | Controls | How to show it matches the official release |
|---|---|---|---|
| `uvm_packer` | Copy common widths in one operation | Mixed widths, unaligned fields, capacity limits and bits remaining | Function equivalence with formal checks |
| `uvm_config_db` and factory | Index hierarchy and type searches | Wildcards, precedence, lookups after configuration or override changes, access records and trace output | Differential tests of API call sequences |
| Register model (RAL) | Reduce repeated address translations and name searches | Nested maps, byte order, write masks and lookups after reconfiguration | Function equivalence for calculations, differential tests for lookups |
| Sequences and phases | Reduce temporary allocations and waits | Arbitration under contention, callback order, end time and random results | Whole-output comparison with three seeds |
| Reporting | Avoid formatting suppressed messages | Severity changes, report catcher calls and error counts | Whole-output comparison |

Fewer temporary objects can change the user's randomize results. Always check
the [random stability](development-plan.md#what-counts-as-identical) condition.

## Measurement plan

1. **Match the work.** Check behavior with [kirimasim-uvm-tests](https://github.com/kurochan001/kirimasim-uvm-tests). Supplement isolated tests with a testbench that runs sequences, transfers and checks. Compare transfer counts, final state, diagnostics and simulation end time.
2. **Isolate the change.** Use builds of the same mode and vary only the optimization. Measure mainly in the compatible mode, and also compare the fix mode before and after the same performance patch. When comparing against the official release, test its defaults and, where applicable, its [existing caches](https://github.com/accellera-official/uvm-core#optional-register-block-search-optimization).
3. **Measure time and memory.** Follow the approach of [kirimasim-bench](https://github.com/kurochan001/kirimasim-bench) to record build time, simulation time, total wall time and peak resident memory. Fix the versions, commands, host configuration, seed, DPI mode, state model and thread count for each comparison. Retain individual trials, medians and ranges.
4. **Check portability.** Repeat the comparison on another simulator. For joint changes with [kirimasim](https://github.com/kurochan001/kirimasim), measure the library and simulator changes separately and then together.

### Separating library and simulator effects

For future joint changes, run four configurations in the same mode. The packer
experiment above used a single simulator build.
[Another page](simulator-costs.md) has the first such comparison, with two
public releases of kirimasim.

| Library | Current kirimasim | Modified kirimasim |
|---|---|---|
| Before optimization | ① Baseline | ② Simulator change only |
| After optimization | ③ Library change only | ④ Both changes |

Compare ① with ③ and ② with ④ to isolate the library's effect on each
simulator build. Compare ① with ② and ③ with ④ to isolate the simulator's
effect. Comparing ① with ④ alone leaves the source of the gain unclear.
