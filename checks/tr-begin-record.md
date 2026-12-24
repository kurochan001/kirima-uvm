# M3 CORE TR-BEGIN-RECORD — recording the transaction when it begins

[日本語](tr-begin-record.ja.md) · [Patch 0053](../patches/0053-transaction-begin-record.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 5.4.2.4 says that when recording is enabled,
`uvm_transaction::begin_tr` opens a new database transaction with
`uvm_tr_stream::open_recorder`, then calls the `record` method inherited from
`uvm_object` to record the current property values, and then links the new
transaction to the parent, if one is given. UVM 2020.3.2 opens the recorder
and links it, but records the transaction only in `end_tr` (group L031).

In the fix mode, [0053](../patches/0053-transaction-begin-record.patch) makes
`begin_tr` call `record` with the recorder it opened, right after opening it
and before linking it to the parent. `end_tr` still records the final
values. `uvm_component::begin_tr` calls `begin_tr` of the transaction, so it
records the begin values too. Without the macro the official code is
compiled and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The two tests of the group fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_TR_BEGIN_RECORD`. The other 919
suite tests that record transactions or use recorders, streams or databases
gave the same results with the builds of 0001 to 0053 in both modes, apart
from the five tests that 0048, 0049 and 0051 change.

[`tr_begin_record_controls.sv`](tr_begin_record_controls.sv) uses a database,
a stream and a recorder that log what they are asked to do. A parent
transaction begins with payload 1, a child begins under it with payload 5
and ends with 6, and the parent ends with 2. The official release and the
compatible-mode build printed the same lines:

| Step | Official release | Fix mode |
|---|---|---|
| The parent begins | open | open, record 1 |
| The child begins | open, link | open, record 5, link |
| The child ends | record 6, close | the same |
| The parent ends | record 2, close | the same |
| A transaction without recording begins and ends | handle 0, nothing | the same |

The compatible-mode build serves as the reverted change. Three mutations of
the fix mode were caught: without the record call after the open without a
parent, the parent began with only an open; without the one after the open
with a parent, the child began with an open and a link; and with the record
call moved after the link, the child recorded after linking. Verilator 5.054
printed the same lines as kirimasim for the official release and the
fix-mode build.

The full-suite results for 0001 to 0058 are in
[FINISH-ITEM-CALLS](finish-item-calls.md#full-suite).

## Limits

- Each recorded transaction is now recorded twice, at its begin and at its
  end. Databases that keep only one set of values per transaction see the
  begin values first and then the end values.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "n53$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-9]-*.patch patches/004[0-9]-*.patch patches/005[0-3]-*.patch
done
for lib in 2020.3.2 2020.3.2-n53compat 2020.3.2-n53fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=tr_begin_record_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/tr_begin_record_controls.sv | grep '^UT:'
done
```

The full-suite commands for 0001 to 0058 are in
[FINISH-ITEM-CALLS](finish-item-calls.md#reproduction).
