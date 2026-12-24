# M3 CORE ROOT-GUARD — the error check of the root at the end of elaboration

[日本語](root-guard.ja.md) · [Patch 0049](../patches/0049-root-end-of-elaboration-guard.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 F.7.3.6 says that `end_of_elaboration_phase` of `uvm_root`
checks whether the default report server has counted any errors, and reports
a fatal if so, so that the simulation does not continue to
`start_of_simulation`. UVM 2020.3.2 makes this check in `phase_started` of
`end_of_elaboration`, before any `end_of_elaboration_phase` runs. Errors
reported in the `end_of_elaboration_phase` of a component are therefore not
checked, and after a build error no `end_of_elaboration_phase` runs before
the fatal (group L066).

In the fix mode, [0049](../patches/0049-root-end-of-elaboration-guard.patch)
moves the check, with the same `BUILDERR` message, to the start of the
`end_of_elaboration_phase` of the root. That phase runs bottom-up, so the
`end_of_elaboration_phase` of every component has run before it. Without the
macro the official code is compiled and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The two tests of the group fail with the official release and the
compatible-mode build. With `KIRIMA_UVM_FIX_ALL` or
`KIRIMA_UVM_FIX_ROOT_GUARD` both printed their expected lines, but each
prints the error that it injects, and `coverage/uvm_reports.json` of the
suite does not declare an error for them. The runner therefore fails them
with `undeclared UVM_ERROR` instead of a difference in the output. The
other 315 suite tests that count errors, use `phase_started` or the end of
elaboration gave the same results with the builds of 0001 to 0049 in both
modes, apart from the two tests that 0048 fixes.

[`root_guard_controls.sv`](root_guard_controls.sv) lets a child component
report an error in `build_phase`, or in `end_of_elaboration_phase` when built
with `-DROOT_GUARD_IN_EOE`. The official release and the compatible-mode
build printed the same lines:

| Error | Official release | Fix mode |
|---|---|---|
| In `build_phase` | `BUILDERR` before any `end_of_elaboration_phase` | `end_of_elaboration_phase` of the child and the test, then `BUILDERR` |
| In `end_of_elaboration_phase` of the child | no fatal; `start_of_simulation_phase` and `report_phase` run | `BUILDERR` after both `end_of_elaboration_phase` calls |

We also made two changes to the fix-mode macros. Keeping the check in
`phase_started` gave the official line for the error in `build_phase`.
Leaving out the check in `end_of_elaboration_phase` let both runs continue
to `report_phase`.

Verilator 5.054 printed the same lines as kirimasim for the official release
and the fix-mode build, in both cases.

The full-suite results for 0001 to 0051 are in
[PHASE-WAIT](phase-wait.md#full-suite).

## Limits

- After an error in a build phase, the fix mode runs the
  `end_of_elaboration_phase` of every component before the fatal. Code there
  that relies on a complete build may then see the incomplete one.
- Errors that the root itself reports in `end_of_elaboration_phase`, such as
  those of the component name check, come after the check and do not stop
  the simulation, as in the official release.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "j49$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-9]-*.patch patches/004[0-9]-*.patch
done
for define in -DROOT_GUARD_IN_BUILD -DROOT_GUARD_IN_EOE; do
  for lib in 2020.3.2 2020.3.2-j49compat 2020.3.2-j49fix; do
    src="$SUITE/third_party/uvm/$lib/src"
    "$KIRIMASIM" --timescale=1ns/1ps --top=root_guard_controls "+incdir+$src" -DUVM_NO_DPI \
      "$define" "$src/uvm_pkg.sv" checks/root_guard_controls.sv | grep '^UT:'
  done
done
```

The full-suite commands for 0001 to 0051 are in
[PHASE-WAIT](phase-wait.md#reproduction).
