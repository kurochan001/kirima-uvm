# M3 CORE HEARTBEAT — restarting a heartbeat and the components it counts

[日本語](heartbeat.ja.md) · [Patch 0033](../patches/0033-heartbeat-restart-tracked.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 10.6.2.6 says that `uvm_heartbeat::start` with a null event
uses the event that was set before, and that it is an error only when the
monitor is running and the event differs from the current one. UVM 2020.3.2
treats a null event as different while the monitor runs, and its error
message then calls `get_name` on the null event, so simulation stops with a
null access (group L080).

F.2.11 says that the heartbeat modes count the tracked components: all of
them, exactly one, or any of them must raise or drop the objection in a
window. UVM 2020.3.2 counts every source of an objection that reaches the
context. An untracked component then makes `UVM_ONE_ACTIVE` see more than
one component (group L064). It also stays in the table that
`UVM_ALL_ACTIVE` checks in every later window.

In the fix mode, [0033](../patches/0033-heartbeat-restart-tracked.patch)
reports `ILHBVNT` only for an event that is not null, and the callback
counts only the components that `set_heartbeat` or `add` registered.
Without the macro the official code is compiled and each line keeps its
number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The three tests of the groups fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_HEARTBEAT`. The other 15 suite tests
that use `uvm_heartbeat` gave the same results with the builds of 0001 to
0033 in both modes. Two of them, which disable a heartbeat with
`set_mode(UVM_NO_HB_MODE)`, still fail and wait for the decision on the READ
group I013.

[`heartbeat_controls.sv`](heartbeat_controls.sv) restarts a heartbeat with
a null event after `stop` and while it runs. It then tracks `actor_a` and
`actor_b` in `UVM_ONE_ACTIVE` mode while `actor_a` and an untracked
`outsider` raise and drop the objection in each window. Last, it switches
to `UVM_ALL_ACTIVE` while both tracked actors do so. A report catcher counts
the `HBFAIL` and `ILHBVNT` reports.

The official release and the compatible-mode build printed the same lines.
They stopped with a null access at the restart while running. With
`SKIP_RUNNING_RESTART` defined, which leaves that restart out, they ran to
the end:

| Step | Official release | Fix mode |
|---|---|---|
| Restart after `stop` | 0 errors | 0 errors |
| Restart while running | null access | 0 errors |
| `UVM_ONE_ACTIVE`, two windows | 2 `HBFAIL` | 0 |
| `UVM_ALL_ACTIVE`, two windows | 2 more `HBFAIL` | 0 |

In the official release the outsider stays in the table, so
`UVM_ALL_ACTIVE` failed in each window although both tracked actors were
active. All builds printed the same unrelated `NO_VISIT_CHECK` warning. A
mutation that counted every source gave the official counts of `HBFAIL`,
and a mutation that kept null as a different event stopped with the null
access.

Verilator 5.054 printed the same lines as kirimasim for the official release
with `SKIP_RUNNING_RESTART` and for the fix-mode build without it.

### Full suite

On the full suite, with four workers, the default seed, `UVM_NO_DPI` and 900
seconds per test, the compatible-mode build of 0001 to 0033 gave the same
verdicts and reasons as the official release on all 2,829 tests, and the same
whole output on all 2,517 tests that print output. Compared with the
fix-mode build of 0001 to 0028 from [LINK-FREED](link-freed.md#full-suite),
the fix-mode build of 0001 to 0033 changed 14 tests and nothing else. Thirteen
now match: the three of [QUEUE-EMPTY](queue-empty.md), the four of
[FIELD-OP](field-op.md), two of [REPORT-RESET](report-reset.md), the one of
[OBJECTORS](objectors.md) and the three of HEARTBEAT. The last one, a test of
REPORT-RESET, prints its expected lines but now fails because the suite does
not declare the error it expects. The build had 2,443 matches, 238 failures
and 148 unsupported.

## Limits

- An untracked component that raises the objection no longer satisfies
  `UVM_ANY_ACTIVE` or `UVM_ONE_ACTIVE` in the fix mode.
- `set_mode(UVM_NO_HB_MODE)` still only reads the mode. The default value of
  the argument is `UVM_NO_HB_MODE`, so whether passing it disables the
  heartbeat is part of the READ decision I013.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "r33$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-3]-*.patch
done
for lib in 2020.3.2 2020.3.2-r33compat 2020.3.2-r33fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  for define in -DSKIP_RUNNING_RESTART -DALL_STEPS; do
    "$KIRIMASIM" --timescale=1ns/1ps --top=heartbeat_controls "+incdir+$src" -DUVM_NO_DPI \
      "$define" "$src/uvm_pkg.sv" checks/heartbeat_controls.sv | grep '^UT:'
  done
done
```

For the full suite, `$SUITE/out/a.json` and `$SUITE/out/cap-a` are the
official run and capture from the [setup](../docs/failures.md#reproduction) and
[the C0 checks](compat.md#reproduction), and `$SUITE/out/m28fix.json` the
fix-mode run of 0001 to 0028 from [LINK-FREED](link-freed.md#reproduction). The
runners exit 1 because failures remain. The comparisons should exit 0.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "r33$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-3]-*.patch
done
cd "$SUITE"
for mode in compat fix; do
  python3 tools/run_with_uvm.py --lock "out/2020.3.2-r33$mode.lock" \
    tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json "out/r33$mode.json"
done
cd "$KIRIMA_UVM"
python3 tools/full_output_uvm.py capture "$SUITE" --lock "$SUITE/out/2020.3.2-r33compat.lock" -- \
  --simulator kirimasim --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-r33compat" -j 4
python3 tools/full_output_uvm.py compare --expect-count 2729 "$SUITE/out/cap-a" "$SUITE/out/cap-r33compat"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/a.json" "$SUITE/out/r33compat.json"
expect=()
for id in $(awk -F, '$1 == "CORE" && $2 ~ /^L(025|026|036|064|072|080|081|083)$/ {print $3}' docs/failures.csv) \
    u06/test_reporting_shared_reset_restores_all_threshold_keys_before_live_filtering; do
  expect+=(--expect-fix "$id")
done
python3 tools/compare_runs.py --expect-count 2829 "${expect[@]}" \
  --expect-reason u06/test_report_handler_reset_clears_pair_severity_override \
  "$SUITE/out/m28fix.json" "$SUITE/out/r33fix.json"
```
