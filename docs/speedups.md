# Why Kirima UVM is faster

[日本語](speedups.ja.md) · [README](../README.md) · [Getting started](getting-started.md) · [Evaluation of the compatible build](compatible-build.md) · [Loads](load.md)

Ten patches make the library faster in both modes. None of them changes what a
testbench can observe. They remove work whose result is already known, or do the
same work in larger steps.

## Three ideas

![Copy a word instead of 32 bits, read a kept list instead of walking it 36 steps, look at the last entry instead of searching 2,000 settings three times.](diagrams/speedups.svg)

The picture shows one example of each idea. With 8 subscribers the official
`get_if` walks 1, 2, 3 and up to 8 entries, 36 in total. We build the list once
after a connection changes and then read it by index.

## The ten patches

The last column compares the library before and after the patch. For 0126 it
gives the time.

| Patch | Operation | Official release | Kirima UVM | Instructions of the kirimasim VM |
|---|---|---|---|---|
| [0118](../checks/fast-functions.md) | Hash for random seeds | Eight steps for each character | One look into a table of 256 entries | Create a component and run its phases: 40% fewer |
| [0119](../checks/fast-functions.md) | Pattern matching without DPI | Compares character by character | Compares the part before the first `*` or `?` at once, and keeps up to 4,096 prepared expressions | `get` among 64 settings: 80% fewer |
| [0120](../checks/fast-functions.md) | Packing fields of up to 64 bits | Copies bit by bit | Copies up to 64 bits at once | 32-bit value: 89% fewer |
| [0121](../checks/fast-state.md) | `write` of an analysis port | Walks the list from its start for each subscriber | Builds the list after a change and reads it by index | 8 subscribers: 41% fewer |
| [0122](../checks/fast-state.md) | Passing an item | Searches the waiting requests twice for locks, three times per item | Returns at once if no lock is requested | 1 sequence: 5% fewer, 16 sequences: 17% fewer |
| [0123](../checks/fast-state.md) | Triggers of events | Builds a list of callbacks even if there are none | Returns at once if there are none | One item: 7% fewer |
| [0124](../checks/fast-state.md) | Start of phases | Walks up to the domain for each component | Keeps the result until a phase gets another parent | Create a component and run its phases: 17% fewer |
| [0125](../checks/fast-state.md) | Config `set` of a new scope | Searches the list of the name three times | A new setting is not in the list, so it only looks at the last entry | After 2,000 others: 99% fewer |
| [0126](../checks/fast-state.md) | `create` with overrides | Calls up to four functions for each override | Goes on without a call if type and name differ | 63 overrides of other types: about half the time |
| [0127](../checks/fast-functions.md) | Packing and unpacking arrays and wide fields | Copies bit by bit | Copies words of 64 bits | Pack, copy and unpack 256 bytes: 77% fewer |

Fewer instructions do not save the same share of time. An instruction that
writes one bit of a long stream takes much longer than an addition, for example.
Arrays of single bits even need about 20 percent more instructions with 0127,
but less time. Verilator compiles to C++ and has no such instructions.
[The table of times](compatible-build.md#time-and-memory) has both simulators.

## Will it help my testbench?

Look for operations that a testbench repeats often. The numbers are instructions
of the kirimasim VM for one operation, from
[the loads](load.md#results-of-the-patches).

| Your testbench has | Example | Official release | Compatible mode |
|---|---|---:|---:|
| Many settings with the same field name | `get` among 1 / 64 | 1,271 / 41,637 | 662 / 7,403 |
| Many `set` calls with the same field name | `set` after 1 / 2,000 others | 18,127 / 146,063 | 1,770 / 1,797 |
| Many factory overrides | `create` with 1 / 64 | 386 / 10,340 | 387 / 5,994 |
| Analysis ports with several subscribers | `write` to 1 / 8 | 120 / 1,219 | 117 / 719 |
| Packing and unpacking | A 32-bit value | 1,493 | 159 |
| Many components | Create one and run its phases, 100 in a group | 39,384 | 19,660 |
| Many sequences on one sequencer | Pass an item among 1 / 16 | 2,599 / 5,089 | 2,287 / 4,057 |

These operations change little or not at all, because their cost is spread over many functions or because a testbench could observe the change:

| Operation | Official release | Compatible mode |
|---|---:|---:|
| Print a message | 922 | 922 |
| Suppress a message by its verbosity | 68 | 68 |
| Raise and drop an objection, 8 levels deep | 8,927 | 8,927 |
| Write and read a register | 15,248 | 14,630 |
| Pack, copy and unpack a string of 256 characters | 38,180 | 34,913 |

A testbench that mostly drives items, prints messages and accesses registers
gains little. In
[the small testbench that we did not write](load.md#a-testbench-that-we-did-not-write)
the time did not change. For short tests on kirimasim the start dominates;
[saving the compiled design](simulator-costs.md#saving-the-compiled-design)
helps more there.

## How we know that the results are the same

| Check | Patches | What it shows |
|---|---|---|
| [Formal check with two tools](../checks/fast-functions.md#how-we-know-that-the-results-are-the-same) | 0118, 0120, 0127 | The old and the new code agree for every input within the size of the model |
| All short inputs and 8 million long pairs | 0119 | Both functions give the same match |
| [Control tests](../checks/fast-state.md#how-we-know-that-the-results-are-the-same) | 0121 to 0126 | Cases built for each patch, such as moved connections, locks and late registration, give the same output |
| Random calls of the API, 12 seeds | 0125, 0126 | The config database, the resource pool and the factory answer the same |
| [Whole output of the test suite](compatible-build.md#what-we-compared) | All | Every line of 2,517 tests is the same with three seeds |
| [Probe](../checks/compat.md#probe) | All | Random state, number of objects, order of events and calls of user hooks are the same |

One exception remains: code that writes to internal members such as `m_parent`
of a phase or the tables `rtab` and `ttab` of the resource pool can defeat a
kept result. The standard does not define these members, and
[the compatible mode does not cover them](development-plan.md#decisions-to-make-first).
