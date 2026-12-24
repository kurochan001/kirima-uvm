# M3 CORE TR-STATE — the state of a transaction between accept or begin and end

[日本語](tr-state.ja.md) · [Patch 0036](../patches/0036-transaction-active-state.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 5.4.2.12 says that `uvm_transaction::is_active` returns 1
only between `begin_tr` and `end_tr`. UVM 2020.3.2 returns 1 while the end
time is unset, so a transaction that was never begun is active (group L029).

5.4.2.9 and 5.4.2.10 say that `enable_recording` and `disable_recording`
generate an error when they are called after `accept_tr` or `begin_tr` and
before `end_tr`. UVM 2020.3.2 changes the stream without a message (groups
L028 and L030). When recording is disabled between `begin_tr` and `end_tr`,
`end_tr` then leaves the open recorder neither closed nor freed.

In the fix mode, [0036](../patches/0036-transaction-active-state.patch)
makes `is_active` also require a begin time. The transaction remembers
whether `accept_tr` or `begin_tr` was called since the last `end_tr`. If
so, `enable_recording` and `disable_recording` report `UVM/TR/RECORDING` as
an error and keep the current stream, so `end_tr` still closes and frees the
open recorder. The library itself never calls these two methods. Without
the macro the official code is compiled and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The six tests of the groups fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_TR_STATE`. The other 58 suite tests
that call `is_active`, the recording methods or `accept_tr`, `begin_tr` and
`end_tr` gave the same results with the builds of 0001 to 0036 in both
modes.

[`tr_state_controls.sv`](tr_state_controls.sv) takes a transaction through
`accept_tr`, `begin_tr` and `end_tr` twice. At each step it prints
`is_active`, calls `disable_recording` and `enable_recording`, and counts
the `UVM/TR/RECORDING` errors. A second transaction records to a stream
that counts its recorders, and its recording is disabled between `begin_tr`
and `end_tr`. The official release and the compatible-mode build printed
the same lines:

| Step | Official release | Fix mode |
|---|---|---|
| New | active, 0 errors | inactive, 0 errors |
| Accepted | active, 0 errors | inactive, 2 errors |
| Begun | active, 0 errors | active, 2 errors |
| Ended | inactive, 0 errors | inactive, 0 errors |
| Accepted again | inactive, 0 errors | inactive, 2 errors |
| Begun again | active, 0 errors | active, 2 errors |
| Ended again | inactive, 0 errors | inactive, 0 errors |
| Recording after disabling it while begun | off | on |
| Recorder after `end_tr` | still open | closed and freed |

Three mutations were each detected: the official `is_active` made the new
and accepted transaction active again, keeping the state open after
`end_tr` gave errors after each end, and changing the stream after the
error left the recorder open.

Verilator 5.054 printed the same lines as kirimasim for the official release
and the fix-mode build.

The full-suite results for 0001 to 0038 are in
[STREAM-WARN](stream-warn.md#full-suite).

## Limits

- Code that switches recording while a transaction is accepted or begun
  gets an error in the fix mode, and the stream stays as it was.
- `do_copy` copies the times but not the remembered state, so a copy of an
  accepted transaction accepts recording changes until its own `accept_tr`
  or `begin_tr`.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "u36$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-6]-*.patch
done
for lib in 2020.3.2 2020.3.2-u36compat 2020.3.2-u36fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=tr_state_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/tr_state_controls.sv | grep '^UT:'
done
```

The full-suite commands for 0001 to 0038 are in
[STREAM-WARN](stream-warn.md#reproduction).
