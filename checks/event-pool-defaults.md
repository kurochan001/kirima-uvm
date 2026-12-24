# M3 CORE EVENT-POOL-DEFAULTS — events in every event pool

[日本語](event-pool-defaults.ja.md) · [Patch 0117](../patches/0117-event-pool-defaults.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 10.4.1 says that by default an event pool contains the events
`begin`, `accept` and `end`. In UVM 2020.3.2 a new pool is empty, and the pool
of a transaction has `begin` and `end` but not `accept` (group L079).

In the fix mode, [0117](../patches/0117-event-pool-defaults.patch) adds the
missing events when a program first asks for the content of an event pool, with
`exists`, `num`, `first`, `last`, `next`, `prev`, `delete`, `print` or a copy.
`get` still creates only the event that it returns, so a transaction whose pool
is not examined has no additional event, and the random numbers of such tests
stay the same. Without the macro the official code is compiled and each line
keeps its number.

## Results on 25 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The test of the group fails with the official release and the compatible-mode
build, and matched its expected output with `KIRIMA_UVM_FIX_ALL` or
`KIRIMA_UVM_FIX_EVENT_POOL_DEFAULTS`.

[`event_pool_controls.sv`](event_pool_controls.sv) examines pools in several
ways. The official release and the compatible-mode build printed the same lines:

| Case | Official release | Fix mode |
|---|---|---|
| New pool: `exists` of the three names, `num` | 0, 0 | 1, 3 |
| Keys forward and backward | none | the three names |
| `accept` added by the user before | that event only | that event, with `begin` and `end` |
| `accept` deleted afterwards | not in the pool | not in the pool |
| Copy of a pool that was not examined | empty | the same three events as in the original |
| Pool of a transaction | `begin`, `end` | the three names |
| Global event pool | empty | the three names |
| Barrier pool, pool of integers | what the user added | the same |

The compatible-mode build serves as the reverted change. Six mutations of the
fix changed between one and ten of the 14 lines. Verilator 5.054 printed the
same lines as kirimasim for the official release and for the fix-mode build. The
84 tests of the suite that use pools or transaction events and matched before
still match.

### Full suite

On the full suite, with four workers, the default seed, `UVM_NO_DPI` and 900
seconds per test, the compatible-mode build of 0001 to 0117 gave the same
verdicts and reasons as the official release on all 2,829 tests, and the same
whole output on all 2,517 tests that print output. Compared with the fix-mode
build of 0001 to 0110 from [PAYLOAD-SETTERS](payload-setters.md#full-suite), the
fix-mode build of 0001 to 0117 changed 15 tests and nothing else, and all 15 now
match: the four of [FRONTDOOR-CLEAR](frontdoor-clear.md), the three of
[PACKER-CAPACITY](packer-capacity.md), the two each of
[ROOT-SEQUENCE](root-sequence.md), [PHASE-SCHEDULE-FIND](phase-schedule-find.md)
and [LOCK-ORDER](lock-order.md), and the one each of
[NONE-VERBOSITY](none-verbosity.md) and EVENT-POOL-DEFAULTS. The build had 2,620
matches, 61 failures and 148 unsupported.

## Limits

- Code that counts the events of a pool, or goes through all of them, sees the
  three events too.
- `uvm_event_pool` stays a specialization of `uvm_object_string_pool`, not the
  class that 10.4.1.1 declares, because other code relies on the type.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM` to
an absolute path. Start in the repository root. These builds serve the pages
from [NONE-VERBOSITY](none-verbosity.md) to EVENT-POOL-DEFAULTS.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "n117$mode" \
    patches/000[1-9]-*.patch patches/00[1-9][0-9]-*.patch patches/010[0-9]-*.patch \
    patches/011[0-7]-*.patch
done
for top in base_limit_controls frontdoor_clear_controls \
  phase_schedule_controls lock_order_controls event_pool_controls; do
  for lib in 2020.3.2 2020.3.2-n117compat 2020.3.2-n117fix; do
    src="$SUITE/third_party/uvm/$lib/src"
    "$KIRIMASIM" --timescale=1ns/1ps --top="$top" "+incdir+$src" -DUVM_NO_DPI \
      "$src/uvm_pkg.sv" "checks/$top.sv" | grep '^UT:'
  done
done
```

For the full suite, `$SUITE/out/a.json` and `$SUITE/out/cap-a` are the official
run and capture from the [setup](../docs/failures.md#reproduction) and
[the C0 checks](compat.md#reproduction), and `$SUITE/out/k110fix.json` the
fix-mode run of 0001 to 0110 from
[PAYLOAD-SETTERS](payload-setters.md#reproduction). The runners exit 1 because
failures remain. The comparisons should exit 0.

```sh
cd "$SUITE"
for mode in compat fix; do
  python3 tools/run_with_uvm.py --lock "out/2020.3.2-n117$mode.lock" \
    tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json "out/n117$mode.json"
done
cd "$KIRIMA_UVM"
python3 tools/full_output_uvm.py capture "$SUITE" --lock "$SUITE/out/2020.3.2-n117compat.lock" -- \
  --simulator kirimasim --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-n117compat" -j 4
python3 tools/full_output_uvm.py compare --expect-count 2729 "$SUITE/out/cap-a" "$SUITE/out/cap-n117compat"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/a.json" "$SUITE/out/n117compat.json"
expect=()
for id in $(awk -F, '$1 $2 ~ /^(PACK(I036|I038|I039)|READ(I002|I004|I014|I046)|SEQL042|COREL079)$/ {print $3}' docs/failures.csv); do
  expect+=(--expect-fix "$id")
done
python3 tools/compare_runs.py --expect-count 2829 "${expect[@]}" \
  "$SUITE/out/k110fix.json" "$SUITE/out/n117fix.json"
```
