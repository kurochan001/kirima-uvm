# M2 ABORT — order of the abort callbacks

[日本語](abort.ja.md) · [Patch 0003](../patches/0003-run-test-abort-order.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 F.7.3.2 lists the steps of `die` in order:

1. Set the core state to `UVM_CORE_PRE_ABORT`.
2. Call `uvm_component::pre_abort` on the hierarchy, bottom-up.
3. Call `pre_abort` on the registered `uvm_run_test_callback` instances (F.6.2.4).
4. Call `report_summarize`.
5. Set the core state to `UVM_CORE_ABORTED`.
6. Call `$finish`.

In UVM 2020.3.2, `uvm_run_test_callback` calls `pre_abort` from
`core_state_change` as soon as the state becomes `UVM_CORE_PRE_ABORT`, inside
step 1. The callbacks therefore run before the components. The comment on the
official `die` lists the steps without step 3.

In the fix mode, [0003](../patches/0003-run-test-abort-order.patch) makes a
notified run-test callback wait. `die` calls the waiting callbacks after the
component hooks, in the order of notification, still in
`UVM_CORE_PRE_ABORT`. A callback deleted through
`uvm_run_test_callback::delete` before its turn is skipped, as the official
notification skips it. Other `uvm_core_state_callback` instances are notified
when the state changes, as before. Without the macro the official code is
compiled and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The [pinned test](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/tests/uF/test_run_test_pre_abort_callbacks_follow_component_cleanup_and_precede_final_aborted_state.sv)
saves data in a child's and its parent's `pre_abort` and reads it in a
callback. On the official release the callback ran first and read `0000`
(`ordered 0`). With `KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_ABORT` it read
`a55a` and the output matched the expectation. The compatible-mode build gave
the same `UT:` lines as the official release for all six suite tests that
use `uvm_run_test_callback`.

[`abort_controls.sv`](abort_controls.sv) reaches `die` through a fatal report.
Components `a` and `b` sit under `env` under the test. Three run-test
callbacks are registered and `r3` is deleted before the fatal report. `r1`
deletes `r2` from its `pre_abort` and calls `die` again. A plain core state
callback `s` records the state changes.

| Library | Trace | Hooks in the wrong state | Summaries |
|---|---|---:|---:|
| Official, and compatible mode | `Rr1 S:PRE_ABORT Ca Cb Cenv Ctest S:ABORTED` | 0 | 1 |
| Fix mode | `S:PRE_ABORT Ca Cb Cenv Ctest Rr1 S:ABORTED` | 0 | 1 |

`r2` and `r3` did not run in either library, and the second `die` returned at
once. Both summaries counted the two messages from the components and the one
from `r1`, so `report_summarize` ran after the callbacks in both.

Verilator 5.054 built the controls with the official release and the fix-mode
build and gave the same three `UT:` lines as kirimasim for each.

On the full suite, with four workers, the default seed, `UVM_NO_DPI` and 900
seconds per test, the compatible-mode build of 0001 to 0003 gave the same
verdicts and reasons as the official release on all 2,829 tests. The fix-mode
build differed from the fix-mode build of 0001 and 0002 only in the target
test, which now matches: 2,317 matches, 378 failures and 134 unsupported.

## Limits

- If a component's `pre_abort` deletes a run-test callback, the fix mode skips
  that callback. The official release had already called it.
- `uvm_coreservice_t::set_core_state` is not part of the standard. If code
  sets `UVM_CORE_PRE_ABORT` directly without `die`, the fix mode calls the
  callbacks only when `die` runs.
- A callback deleted through `uvm_core_state_callback::delete` instead of
  `uvm_run_test_callback::delete` after notification still runs.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "a3$mode" \
    patches/0001-field-op-flags.patch patches/0002-field-write-mask.patch \
    patches/0003-run-test-abort-order.patch
done
for lib in 2020.3.2 2020.3.2-a3compat 2020.3.2-a3fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=abort_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/abort_controls.sv | grep '^UT:'
done
```

For the full suite, `$SUITE/out/a.json` is the official run from the
[setup](../docs/failures.md#reproduction), and `$SUITE/out/c0fix.json` the
fix-mode run of 0001 and 0002 from [the C0 checks](compat.md#reproduction).
The runners exit 1 because failures remain. The comparisons should exit 0.

```sh
cd "$SUITE"
for mode in compat fix; do
  python3 tools/run_with_uvm.py --lock "out/2020.3.2-a3$mode.lock" \
    tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json "out/a3$mode.json"
done
cd "$KIRIMA_UVM"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/a.json" "$SUITE/out/a3compat.json"
python3 tools/compare_runs.py --expect-count 2829 \
  --expect-fix uF/test_run_test_pre_abort_callbacks_follow_component_cleanup_and_precede_final_aborted_state \
  "$SUITE/out/c0fix.json" "$SUITE/out/a3fix.json"
```
