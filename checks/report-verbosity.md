# M3 CORE REPORT-VERBOSITY — the default verbosity of the package report functions

[日本語](report-verbosity.ja.md) · [Patch 0035](../patches/0035-global-report-verbosity.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 F.3.2.3 gives `UVM_NONE` as the default verbosity of the
package function `uvm_report` for warnings, errors and fatals, and of the
package function `uvm_report_warning`. Infos default to `UVM_MEDIUM`.
UVM 2020.3.2 makes `uvm_report` default to `UVM_LOW` for errors and to
`UVM_MEDIUM` for warnings, and `uvm_report_warning` default to
`UVM_MEDIUM` (groups L158 and L159). The methods of `uvm_report_object`
already use the defaults of the standard.

In the fix mode, [0035](../patches/0035-global-report-verbosity.patch) uses
the defaults of the standard. Only infos are filtered by verbosity, so the
change shows only in the verbosity of the report message that catchers and
the report server see. Without the macro the official code is compiled and
each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The test of L159, which calls `uvm_report_warning` and the other helpers,
fails with the official release and the compatible-mode build, and matched
its expected output with `KIRIMA_UVM_FIX_ALL` or
`KIRIMA_UVM_FIX_REPORT_VERBOSITY`. The other suite tests that mention
`uvm_time`, `uvm_tlm_time` or the package report functions gave the same
results with the builds of 0001 to 0035 in both modes.

The test of L158 still fails on kirimasim. The default of `uvm_report`
depends on its `severity` argument, and kirimasim evaluates that default
with the severity of the previous call. The test calls `uvm_report` once
for each severity, so the warning gets the default of the info before it.
On Verilator 5.054 the same test failed with the official release and
matched its expected output with the fix-mode build.

[`report_verbosity_controls.sv`](report_verbosity_controls.sv) sets the
verbosity of the root to `UVM_DEBUG` and prints the verbosity that a report
catcher sees for each package function called without a verbosity. It
calls `uvm_report` twice with each severity and prints the second, so that
kirimasim sees the right severity. It then sets the verbosity of the root
to `UVM_NONE` and counts the reports that are not filtered. The official
release and the compatible-mode build printed the same lines:

| Call | Official release | Fix mode |
|---|---|---|
| `uvm_report` info | 200 | 200 |
| `uvm_report` warning | 200 | 0 |
| `uvm_report` error | 100 | 0 |
| `uvm_report` fatal | 0 | 0 |
| `uvm_report_info` | 200 | 200 |
| `uvm_report_warning` | 200 | 0 |
| `uvm_report_error` and `uvm_report_fatal` | 0 | 0 |

At `UVM_NONE` both builds filtered the infos and showed the warnings and
errors. A mutation that gave warnings `UVM_MEDIUM` in `uvm_report` changed
only the warning row.

Verilator 5.054 printed the same lines as kirimasim for the official release
and the fix-mode build.

The full-suite results for 0001 to 0038 are in
[STREAM-WARN](stream-warn.md#full-suite).

## Limits

- On kirimasim, a call of `uvm_report` without a verbosity gets the default
  for the severity of the previous call. The library cannot fix that without
  changing how the default is written.
- A catcher or report server that reads the verbosity of a warning or an
  error from these functions sees `UVM_NONE` in the fix mode.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "t35$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-5]-*.patch
done
for lib in 2020.3.2 2020.3.2-t35compat 2020.3.2-t35fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=report_verbosity_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/report_verbosity_controls.sv | grep '^UT:'
done
```

The full-suite commands for 0001 to 0038 are in
[STREAM-WARN](stream-warn.md#reproduction).
