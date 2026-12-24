# M3 CORE PHASE-WAIT — UVM_EQ and UVM_NE with UVM_PHASE_UNINITIALIZED

[日本語](phase-wait.ja.md) · [Patch 0051](../patches/0051-phase-wait-uninitialized.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 9.3.1.8.3 says that `uvm_phase::wait_for_state` waits until
the phase compares with the given state and operator, and F.2.5.3 says that
`UVM_EQ` means equal and `UVM_NE` not equal. UVM 2020.3.2 tests `UVM_EQ` and
`UVM_NE` with a bitwise AND, which also lets a caller wait for any state of a
mask. `UVM_PHASE_UNINITIALIZED` is 0, so a wait for it with `UVM_EQ` never
returns, and one with `UVM_NE` returns at once, even while the phase is in
that state (group L160).

In the fix mode, [0051](../patches/0051-phase-wait-uninitialized.patch) makes
`UVM_EQ` also return when the state is equal, and `UVM_NE` also wait while it
is. Waits for other states and for masks of states are unchanged. Without
the macro the official code is compiled and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The test of the group fails with the official release and the
compatible-mode build, and matched its expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_PHASE_WAIT`. The other 215 suite
tests that wait for phase states or name the operators gave the same results
with the builds of 0001 to 0051 in both modes, apart from the four tests that
0048 and 0049 change.

[`phase_wait_controls.sv`](phase_wait_controls.sv) starts waiters on a phase
in `UVM_PHASE_UNINITIALIZED`, moves the phase to `UVM_PHASE_DORMANT` and then
to `UVM_PHASE_EXECUTING` with `set_state`, and prints when each waiter
returned. The official release and the compatible-mode build printed the
same lines:

| Wait | Official release | Fix mode |
|---|---|---|
| `UVM_EQ` with `UVM_PHASE_UNINITIALIZED` | never | at the start |
| `UVM_NE` with `UVM_PHASE_UNINITIALIZED` | at the start | after `UVM_PHASE_DORMANT` |
| `UVM_EQ` with `UVM_PHASE_DORMANT` | after `UVM_PHASE_DORMANT` | the same |
| `UVM_NE` with `UVM_PHASE_DORMANT` | at the start | the same |
| `UVM_EQ` with the mask of `UVM_PHASE_STARTED` and `UVM_PHASE_EXECUTING` | after `UVM_PHASE_EXECUTING` | the same |
| `UVM_NE` with the same mask | at the start | the same |
| `UVM_LTE` with `UVM_PHASE_UNINITIALIZED` | at the start | the same |

The compatible-mode build serves as the reverted change. Two mutations of
the fix mode were caught: with the `UVM_EQ` condition alone reverted, the
first wait never returned, and with the `UVM_NE` condition alone reverted,
the second returned at the start. Verilator 5.054 printed the same lines as
kirimasim for the official release and the fix-mode build.

### Full suite

On the full suite, with four workers, the default seed, `UVM_NO_DPI` and 900
seconds per test, the compatible-mode build of 0001 to 0051 gave the same
verdicts and reasons as the official release on all 2,829 tests, and the same
whole output on all 2,517 tests that print output. Compared with the
fix-mode build of 0001 to 0046 from [CB-NEXT](cb-next.md#full-suite), the
fix-mode build of 0001 to 0051 changed seven tests and nothing else. Five now
match: the one of [ABSTRACT-PARENT](abstract-parent.md), the two of
[PHASE-READY-LIMIT](phase-ready-limit.md), the one of
[PHASE-FIND](phase-find.md) and the one of PHASE-WAIT. The two of
[ROOT-GUARD](root-guard.md) print their expected lines, but fail because the
suite does not declare the error they inject. The build had 2,478 matches,
203 failures and 148 unsupported.

## Limits

- A caller that waited with `UVM_NE` and `UVM_PHASE_UNINITIALIZED` to return
  at once now waits until the phase leaves that state.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "l51$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-9]-*.patch patches/004[0-9]-*.patch patches/005[01]-*.patch
done
for lib in 2020.3.2 2020.3.2-l51compat 2020.3.2-l51fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=phase_wait_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/phase_wait_controls.sv | grep '^UT:'
done
```

For the full suite, `$SUITE/out/a.json` and `$SUITE/out/cap-a` are the
official run and capture from the [setup](../docs/failures.md#reproduction) and
[the C0 checks](compat.md#reproduction), and `$SUITE/out/f46fix.json` the
fix-mode run of 0001 to 0046 from [CB-NEXT](cb-next.md#reproduction).
The runners exit 1 because failures remain. The comparisons should exit 0.

```sh
cd "$SUITE"
for mode in compat fix; do
  python3 tools/run_with_uvm.py --lock "out/2020.3.2-l51$mode.lock" \
    tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json "out/l51$mode.json"
done
cd "$KIRIMA_UVM"
python3 tools/full_output_uvm.py capture "$SUITE" --lock "$SUITE/out/2020.3.2-l51compat.lock" -- \
  --simulator kirimasim --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-l51compat" -j 4
python3 tools/full_output_uvm.py compare --expect-count 2729 "$SUITE/out/cap-a" "$SUITE/out/cap-l51compat"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/a.json" "$SUITE/out/l51compat.json"
expect=()
for id in $(awk -F, '$1 == "CORE" && $2 ~ /^L(063|075|077|160)$/ {print $3}' docs/failures.csv); do
  expect+=(--expect-fix "$id")
done
for id in $(awk -F, '$1 == "CORE" && $2 == "L066" {print $3}' docs/failures.csv); do
  expect+=(--expect-reason "$id")
done
python3 tools/compare_runs.py --expect-count 2829 "${expect[@]}" \
  "$SUITE/out/f46fix.json" "$SUITE/out/l51fix.json"
```
