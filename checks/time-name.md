# M3 CORE TIME-NAME — the default name of uvm_time

[日本語](time-name.ja.md) · [Patch 0034](../patches/0034-time-default-name.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 5.6.2.1 gives `"uvm_time"` as the default value of the
name argument of `uvm_time::new`. UVM 2020.3.2 uses `"uvm_tlm_time"`, the
name of the typedef in 12.3.9 (groups L069 and L086).

In the fix mode, [0034](../patches/0034-time-default-name.patch) makes the
default name `"uvm_time"`. The name appears in `get_name` and in the error
messages of `incr` and `decr`. Without the macro the official code is
compiled and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The two tests of the groups fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_TIME_NAME`. The other suite tests
that mention `uvm_time`, `uvm_tlm_time` or the package report functions
gave the same results with the builds of 0001 to 0035 in both modes.

[`time_name_controls.sv`](time_name_controls.sv) constructs `uvm_time` and
`uvm_tlm_time` without a name and with one, and decrements an unnamed time
by a negative value. The official release and the compatible-mode build
printed the same lines:

| Value | Official release | Fix mode |
|---|---|---|
| `uvm_time` without a name | `uvm_tlm_time` | `uvm_time` |
| `uvm_tlm_time` without a name | `uvm_tlm_time` | `uvm_time` |
| With the name `named` | `named` | `named` |
| Error of `decr` | `... variable uvm_tlm_time by a negative value` | `... variable uvm_time by a negative value` |

The error message itself still says `uvm_tlm_time variable` in both modes.
A mutation that kept the official name gave the official lines.

Verilator 5.054 printed the same lines as kirimasim for the official release
and the fix-mode build.

The full-suite results for 0001 to 0038 are in
[STREAM-WARN](stream-warn.md#full-suite).

## Limits

- Code that compares the name of an unnamed time with `"uvm_tlm_time"` sees
  `"uvm_time"` in the fix mode.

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
  "$KIRIMASIM" --timescale=1ns/1ps --top=time_name_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/time_name_controls.sv | grep '^UT:'
done
```

The full-suite commands for 0001 to 0038 are in
[STREAM-WARN](stream-warn.md#reproduction).
