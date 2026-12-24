# M3 CORE REPORT-RESET — resetting the settings of severity and id pairs

[日本語](report-reset.ja.md) · [Patch 0031](../patches/0031-report-handler-reset-pairs.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 6.3.8.3 says that `reset_report_handler` resets the report
handler to its default settings and clears any changes made with the
override configuration methods of 6.3.7. These include the verbosity,
action, file and severity override for a severity and id pair. UVM
2020.3.2 `uvm_report_handler::initialize` recreates the tables for ids and
severity overrides, and sets the severity actions and files again. It keeps
the four tables for severity and id pairs, so a reset leaves their settings
in place (groups L032 and L072, three tests).

In the fix mode, [0031](../patches/0031-report-handler-reset-pairs.patch)
makes `initialize` empty those four tables too. The handler calls
`initialize` when it is constructed, where the tables are already empty,
and `reset_report_handler` calls it. Without the macro the official code is
compiled and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The three tests of the groups fail with the official release and the
compatible-mode build. With `KIRIMA_UVM_FIX_ALL` or
`KIRIMA_UVM_FIX_REPORT_RESET`, two of them matched their expected output.
The third, a test of L032, printed its expected lines too, but it expects an
error that it prints after the reset, and `coverage/uvm_reports.json` of the
suite does not declare an error for it. The runner therefore fails it with
`undeclared UVM_ERROR` instead of a difference in the output. The other 45
suite tests that use report handlers or severity and id settings gave the
same results with the builds of 0001 to 0031 in both modes.

[`report_reset_controls.sv`](report_reset_controls.sv) sets a verbosity, an
action, a file and a severity override for severity and id pairs, and a
verbosity for an id alone, on a report object. It prints them, with the
severity under which a catcher sees an error of the overridden pair, before
and after `reset_report_handler`. The official release cannot emulate the
fix, so the controls have no define. The official release and the
compatible-mode build printed the same lines. Before the reset all builds
printed the settings. After it, all builds returned the verbosity of the
id to the default. Only the fix-mode build returned the pair settings to
the defaults:

| After the reset | Official release | Fix mode |
|---|---|---|
| Verbosity of the pair | 500 | 200 |
| Action of the pair | 0 | 1 (`UVM_DISPLAY`) |
| File of the pair is the set file | 1 | 0 |
| The error of the pair is seen as | `UVM_INFO` | `UVM_ERROR` |
| Verbosity of the id | 200 | 200 |

Each of two mutations changed the output: leaving the severity overrides in
place kept the error as `UVM_INFO`, and leaving the actions in place kept
the action 0.

Verilator 5.054 printed the same lines as kirimasim for the official release
and the fix-mode build.

The full-suite results for 0001 to 0033 are in
[HEARTBEAT](heartbeat.md#full-suite).

## Limits

- Code that set the settings of severity and id pairs and then reset the
  handler, expecting the pair settings to stay, loses them in the fix mode.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "p31$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-1]-*.patch
done
for lib in 2020.3.2 2020.3.2-p31compat 2020.3.2-p31fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=report_reset_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/report_reset_controls.sv | grep '^UT:'
done
```

The full-suite commands for 0001 to 0033 are in
[HEARTBEAT](heartbeat.md#reproduction).
