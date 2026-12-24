# M3 BUILD CORE-SERVICE-BASE — core services with the methods of the standard

[日本語](core-service-base.ja.md) · [Patch 0100](../patches/0100-core-service-base.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 F.4.1.4 lists the pure virtual methods of `uvm_coreservice_t`.
The class of UVM 2020.3.2 declares four more pure virtual methods:
`get_phase_hopper`, `get_test_runner`, `set_core_state` and `initialize`. A core
service that extends `uvm_coreservice_t` and implements every method of the
standard therefore does not compile (group L156).

In the fix mode, [0100](../patches/0100-core-service-base.patch) gives these
four methods an implementation, which passes the call to one object of
`uvm_default_coreservice_t`. The object is created at the first call. Classes
that extend `uvm_default_coreservice_t` do not change. Without the macro the
official code is compiled and each line keeps its number.

## Results on 25 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The test of the group fails with the official release and the compatible-mode
build, and matched its expected output with `KIRIMA_UVM_FIX_ALL` or
`KIRIMA_UVM_FIX_CORE_SERVICE_BASE`.

[`core_service_controls.sv`](core_service_controls.sv) has a core service that
extends `uvm_coreservice_t` and implements only the methods of the standard. It
passes them on to a default service, and a small test runs with it. The official
release and the compatible-mode build rejected the file with the same error,
which names `get_phase_hopper`. The fix-mode build ran it:

| Moment | Result |
|---|---|
| After `uvm_init` with this service | initialized, default printer set |
| In `build_phase` | the service is in use, and repeated calls return the same phase hopper and test runner |
| In `run_phase`, after a delay | state `UVM_CORE_RUNNING` |
| In `final_phase` | no errors |

The compatible-mode build serves as the reverted change. All three mutations of
the fix changed the output: one to five lines each. Verilator 5.054 printed the
same five lines as kirimasim for the fix-mode build.

### Full suite

On the full suite, with four workers, the default seed, `UVM_NO_DPI` and 900
seconds per test, the compatible-mode build of 0001 to 0100 gave the same
verdicts and reasons as the official release on all 2,829 tests, and the same
whole output on all 2,517 tests that print output. Compared with the fix-mode
build of 0001 to 0093 from [FIELD-BYTE-LANES](field-byte-lanes.md#full-suite),
the fix-mode build of 0001 to 0100 changed 17 tests and nothing else, and all 17
now match: the six of [FLUSH-SETTINGS](flush-settings.md), the four of
[PRINTER-COLUMNS](printer-columns.md), the two each of [CONFIG-OP](config-op.md)
and [COMPONENT-RENAME](component-rename.md), and the one each of
[EVENT-WAITERS](event-waiters.md), [GLOB-PLUS](glob-plus.md) and
CORE-SERVICE-BASE. The build had 2,588 matches, 93 failures and 148 unsupported.

## Limits

- A core service that returns its own phase hopper or test runner still has to
  override these methods, as before.
- The core states and the callbacks for their changes are those of the library,
  so a service that replaces `set_core_state` has to keep them up to date
  itself.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM` to
an absolute path. Start in the repository root. These builds serve the pages
from [EVENT-WAITERS](event-waiters.md) to CORE-SERVICE-BASE. The official
release and the compatible-mode build reject `core_service_controls.sv`, so the
loop prints nothing for them.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "f100$mode" \
    patches/000[1-9]-*.patch patches/00[1-9][0-9]-*.patch patches/0100-*.patch
done
for top in base_policy_controls base_event_controls core_service_controls; do
  for lib in 2020.3.2 2020.3.2-f100compat 2020.3.2-f100fix; do
    src="$SUITE/third_party/uvm/$lib/src"
    "$KIRIMASIM" --timescale=1ns/1ps --top="$top" "+incdir+$src" -DUVM_NO_DPI \
      "$src/uvm_pkg.sv" "checks/$top.sv" | grep '^UT:'
  done
done
```

For the full suite, `$SUITE/out/a.json` and `$SUITE/out/cap-a` are the official
run and capture from the [setup](../docs/failures.md#reproduction) and
[the C0 checks](compat.md#reproduction), and `$SUITE/out/c93fix.json` the
fix-mode run of 0001 to 0093 from
[FIELD-BYTE-LANES](field-byte-lanes.md#reproduction). The runners exit 1 because
failures remain. The comparisons should exit 0.

```sh
cd "$SUITE"
for mode in compat fix; do
  python3 tools/run_with_uvm.py --lock "out/2020.3.2-f100$mode.lock" \
    tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json "out/f100$mode.json"
done
cd "$KIRIMA_UVM"
python3 tools/full_output_uvm.py capture "$SUITE" --lock "$SUITE/out/2020.3.2-f100compat.lock" -- \
  --simulator kirimasim --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-f100compat" -j 4
python3 tools/full_output_uvm.py compare --expect-count 2729 "$SUITE/out/cap-a" "$SUITE/out/cap-f100compat"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/a.json" "$SUITE/out/f100compat.json"
expect=()
for id in $(awk -F, '$1 $2 ~ /^(BUILDL156|CORE(L024|L039|L078)|DPIL157|RECORD(L013|L045|L097|L100|L107|L108))$/ {print $3}' docs/failures.csv); do
  expect+=(--expect-fix "$id")
done
python3 tools/compare_runs.py --expect-count 2829 "${expect[@]}" \
  "$SUITE/out/c93fix.json" "$SUITE/out/f100fix.json"
```
