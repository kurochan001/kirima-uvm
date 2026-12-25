# C3 — Ports, locks, callbacks, phases, settings and overrides

[日本語](fast-state.ja.md) · [C2 checks](fast-functions.md) · [Loads](../docs/load.md) · [Plan](../docs/development-plan.md#compatible-mode-stages)

Patches 0121 to 0126 speed up operations that depend on the state of the
library: connections, waiting requests, callbacks, phases, resources and
overrides. They replace official code in both modes. A formal model of such code
would have to cover the whole library, so we compare complete outputs instead.

| Patch | Operation | What it does now |
|---|---|---|
| [0121](../patches/0121-port-list.patch) | `get_if` of ports, which an analysis port calls for each subscriber | Walks the array of implementations once after a change and keeps the handles in a queue |
| [0122](../patches/0122-lock-scan.patch) | `grant_queued_locks` of sequencers, which runs three times for each item | Returns when no waiting request is a lock |
| [0123](../patches/0123-callback-list.patch) | `get_all` of callbacks, which runs twice for each trigger of an event | Returns when the object has no callbacks and none are registered for all objects |
| [0124](../patches/0124-phase-domain.patch) | `get_domain` of phases, which runs for each component that a phase visits | Keeps the domain until some phase gets another parent |
| [0125](../patches/0125-resource-set.patch) | `uvm_config_db::set` of a new scope | Recognizes a new resource without searching the resources of the same name three times |
| [0126](../patches/0126-override-scan.patch) | The search for an override, which runs for each create | Skips an override that differs in both the type and the type name without calling a function |

## Results on 25 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`. "Before" is the library with
0001 to 0120. The [loads](../docs/load.md) give the instructions of the
kirimasim VM for one operation:

| Load | Entries | Compatible mode before | Compatible mode after | Fix mode before | Fix mode after |
|---|---:|---:|---:|---:|---:|
| Write to an analysis port | 1 | 120 | 117 | 120 | 117 |
| | 8 | 1,219 | 719 | 1,219 | 719 |
| Pass one item to a driver | 1 | 2,599 | 2,286 | 2,835 | 2,518 |
| | 16 | 5,089 | 4,056 | 5,850 | 4,633 |
| Create a component and run its phases | 100 | 23,663 | 19,658 | 23,731 | 19,725 |
| Config database set of a new scope | 1 | 18,046 | 1,769 | 18,523 | 2,246 |
| | 2,000 | 146,009 | 1,796 | 146,516 | 2,303 |
| Drive, observe and compare one random item | 10 | 5,319 | 4,982 | 5,702 | 5,354 |
| Write and read one register | 64 | 15,248 | 14,622 | 16,288 | 15,576 |

The other loads in [the table of C1](../docs/load.md#cost-of-one-operation) kept
their counts in both modes. A set no longer depends on the number of earlier
settings with the same name. In each mode every load printed the same output
before and after the patches.

We also measured processor time. For the two operations with a large gain, five
runs alternate between the libraries (`--clock cpu_seconds`). The brackets give
the widest range that the samples allow.

| Load | Entries | Before (µs) | After (µs) |
|---|---:|---:|---:|
| Write to an analysis port | 8 | 87 (85–91) | 61 (59–63) |
| Config database set of a new scope | 1 | 850 (618–950) | 96 (16–473) |
| | 2,000 | 5,971 (5,743–6,250) | 226 (31–317) |

The other gains are smaller than the variation of single operations. We
therefore ran `uvm_load` with many more operations and compared 21 pairs of
runs, one with each library, in alternating order. The times include
compilation, so the saving for one operation is a little larger.

| Load | Entries | Operations | Median time of a pair | Faster pairs | Sign test |
|---|---:|---:|---:|---:|---:|
| Create a component and run its phases | 100 | 3,000 | 5.1% less | 21 of 21 | p < 0.0001 |
| Pass one item to a driver | 1 | 15,000 | 3.8% less | 19 of 21 | p = 0.0002 |
| | 16 | 12,000 | 5.3% less | 20 of 21 | p < 0.0001 |
| Drive, observe and compare one random item | 10 | 6,000 | 2.3% less | 18 of 21 | p = 0.0015 |

We chose the sign test before this measurement. An earlier one with 15 pairs
also found 13 to 14 faster pairs for each load, but a test that ignores the
pairs was not conclusive, because the load of the machine changed during the
runs.

### Overrides of the factory

0126 followed later. Here "before" is the library with 0001 to 0125 and "after"
the one with 0001 to 0127, which also holds the
[packing of arrays](fast-functions.md#arrays-wide-fields-and-strings). The
columns without a unit are instructions, and the times come from five
alternating runs of the compatible mode with `--clock cpu_seconds`.

| Overrides of other types | Compatible mode before | Compatible mode after | Fix mode before | Fix mode after | Time before (µs) | Time after (µs) |
|---:|---:|---:|---:|---:|---:|---:|
| 0 | 386 | 387 | 386 | 387 | 34 (7–69) | 30 (11–74) |
| 63 | 10,592 | 5,994 | 10,592 | 5,994 | 724 (431–783) | 284 (174–356) |

The overrides of this load name types that are not registered. With 63 overrides
of registered types, a temporary module took 4,691 instead of 5,509 instructions
for each create, and the median time of three runs fell from 432 to 227 µs.

The counts of the other loads rose by at most eight instructions for each
operation, and every load printed the same output.

### Full suite

We ran the full suite with six workers for each build, `UVM_NO_DPI` and 900
seconds per test. With the default seed, the compatible-mode build of 0001 to
0125 gave the same verdicts and reasons as the official release on all 2,829
tests, and the fix-mode build gave the same ones as the fix-mode build of 0001
to 0117. It still has 2,620 matches, 61 failures and 148 unsupported.

We compared the whole output with the default seed, 1 and 73. With each seed it
was the same on all 2,517 tests that print output in the compatible mode and on
all 2,562 in the fix mode.

We repeated all of this with the builds of 0001 to 0127, again against the
official release and the fix-mode build of 0001 to 0117. The results were the
same.

## How we know that the results are the same

**Controls.** Each control prints what a testbench can observe of the changed
operation. On kirimasim the output was the same before and after the patches in
both modes, and the compatible mode printed the same as the official release.
Verilator 5.054 confirmed the output of the compatible mode.

| Control | What it covers |
|---|---|
| [`port_list_controls.sv`](port_list_controls.sv) | The order of `get_if` and of the writes, indexes outside the list, ports without and with several subscribers, exports in between, and the list before and after the bindings are resolved |
| [`lock_scan_controls.sv`](lock_scan_controls.sv) | Items, locks and grabs of six sequences with every arbitration mode, and a lock request whose process is killed |
| [`callback_list_controls.sv`](callback_list_controls.sv) | `get_all` without callbacks, with callbacks for all objects and for single objects, and into a list that is not empty |
| [`phase_domain_controls.sv`](phase_domain_controls.sv) | `get_domain` while schedules are put together and move to another domain, and the phase hooks of three domains |
| [`override_scan_controls.sv`](override_scan_controls.sv) | The override that the factory finds for types, names, aliases, parameterized types with the same name and types that are registered late, and how often it asks a type for its name |

**Random calls.** [`api_sequences.sv`](api_sequences.sv) makes random calls of
the config database, the resource pool and the factory: sets and gets with
wildcards, precedences, changes of the scope, deleted resources, resources
without a name, type and instance overrides. It prints every result, the records
of the accesses and the lists of the pool and the factory. `+TRACE` adds the
trace of the databases. With 600 calls and 12 seeds, each with and without the
trace, the output was the same before and after the patches in both modes. For
the compatible mode, six seeds were also the same with
`UVM_DISABLE_RESOURCE_POOL_SHARED_QUEUE` and three with Verilator.
We repeated the 12 seeds in both modes for 0126.

**Wrong versions.** We made 18 wrong or changed versions of the five patches.
The controls and the random calls found 16. The other two do not change a
result: one drops a line that empties the kept list of a port at a point where
the library has not filled it yet, and the other also keeps the result that a
phase has no domain. Two more versions created one extra object inside the
library. The [compatibility probe](compat.md) found the one in `get_if` with all
three seeds, and the random calls found the one in the resource pool.

For 0126 we made seven more versions, and the control found six. The other one
leaves out a check for overrides whose type is registered later. The official
registration already fills in the type of these overrides, so the check only
guards against changes there.

**The library as a whole.** The probe records the random state, the number of
objects and the order in which processes wake up. Its output was identical
before and after the patches in both modes with the default seed, 1 and 73.

## Limits

- The gain depends on the load. A testbench with one subscriber per port, few
  settings and few components gains little.
- The patches rely on the library changing its own tables. Code that writes
  `rtab` or `ttab` of the resource pool, or the protected `m_parent` of a phase,
  is outside
  [the promise of the compatible mode](../docs/development-plan.md#decisions-to-make-first).
- The factory still walks all overrides for each create. It only spends less on
  those that do not match.
- Instructions describe only the kirimasim VM. On Verilator
  [the gains differ](../docs/load.md#results-of-the-patches).
- The times come from a machine that other work shared.
- The kirimasim build of these times contains assertions. In three loads it took
  1.5 to 2 times as long as the public releases 0.7.0 and 0.7.2, with almost the
  same number of instructions.
  [The evaluation](../docs/compatible-build.md#time-and-memory) gives times on a
  public release.

## Reproduction

Follow the [setup](../docs/failures.md#reproduction) for `KIRIMA_UVM`, `SUITE`
and `KIRIMASIM` and start in the repository root. Use new output paths when
repeating the runs.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "p120$mode" patches/00*.patch patches/010*.patch patches/011*.patch patches/0120*.patch
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "p125$mode" patches/00*.patch patches/010*.patch patches/011*.patch patches/012[0-5]*.patch
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "p127$mode" patches/00*.patch patches/010*.patch patches/011*.patch patches/012[0-7]*.patch
done
uvm="$SUITE/third_party/uvm"

for lib in 2020.3.2 2020.3.2-p120compat 2020.3.2-p125compat 2020.3.2-p127compat 2020.3.2-p120fix 2020.3.2-p125fix 2020.3.2-p127fix; do
  for top in port_list_controls lock_scan_controls callback_list_controls phase_domain_controls override_scan_controls; do
    "$KIRIMASIM" --timescale=1ns/1ps --top="$top" "+incdir+$uvm/$lib/src" \
      -DUVM_NO_DPI "$uvm/$lib/src/uvm_pkg.sv" "checks/$top.sv"
  done
  for seed in $(seq 1 12); do
    "$KIRIMASIM" --timescale=1ns/1ps --top=api_sequences --seed="$seed" "+incdir+$uvm/$lib/src" \
      -DUVM_NO_DPI "$uvm/$lib/src/uvm_pkg.sv" checks/api_sequences.sv +CALLS=600 +TRACE
  done
done

python3 checks/compat_probe.py "$uvm/2020.3.2" "$uvm/2020.3.2-p125compat" "$uvm/2020.3.2-p127compat" --kirimasim "$KIRIMASIM"
python3 checks/compat_probe.py "$uvm/2020.3.2-p120fix" "$uvm/2020.3.2-p125fix" "$uvm/2020.3.2-p127fix" --kirimasim "$KIRIMASIM"
python3 tools/measure_load.py "$uvm/2020.3.2-p120compat" "$uvm/2020.3.2-p125compat" --kirimasim "$KIRIMASIM"
python3 tools/measure_load.py "$uvm/2020.3.2-p125compat" "$uvm/2020.3.2-p127compat" --kirimasim "$KIRIMASIM"
```

The first four libraries have to print the same lines for each control and seed,
and so do the last three. File paths in the messages differ by the name of the
library.
