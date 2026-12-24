# M3 CORE FREE-STREAM — freeing a stream of a component

[日本語](free-stream.ja.md) · [Patch 0041](../patches/0041-component-free-stream.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 13.1.7.10 says that after `uvm_component::free_tr_stream`
the next call of `get_tr_stream` creates a new stream. UVM 2020.3.2 looks the
stream up by its name and stream type name, but deletes the entry by
`get_type_name`, the name of the stream class. The cached entry stays, so
`get_tr_stream` returns the freed stream again (group L089).

In the fix mode, [0041](../patches/0041-component-free-stream.patch) deletes
the entry by the stream type name. Without the macro the official code is
compiled and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The test of the group fails with the official release and the
compatible-mode build, and matched its expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_FREE_STREAM`. The other six suite
tests that use the stream or database methods of components gave the same
results with the builds of 0001 to 0041 in both modes.

[`free_stream_controls.sv`](free_stream_controls.sv) gets two streams for a
component from a database that counts the streams it opens. It frees one,
gets both again, and then frees a stream that the component does not hold.
The official release and the compatible-mode build printed the same lines:

| Step | Official release | Fix mode |
|---|---|---|
| Two streams | 2 opened | 2 opened |
| `get_tr_stream` after freeing one | the freed stream again | a new stream, 3 opened |
| The other stream | the same stream | the same stream |
| Freeing a stream the component does not hold | kept open, cache unchanged | the same |

Verilator 5.054 printed the same lines as kirimasim for the official release
and the fix-mode build.

The full-suite results for 0001 to 0046 are in
[CB-NEXT](cb-next.md#full-suite).

## Limits

- None known. Code that kept using a freed stream from `get_tr_stream` now
  gets a new open stream in the fix mode.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "z41$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-9]-*.patch patches/004[0-1]-*.patch
done
for lib in 2020.3.2 2020.3.2-z41compat 2020.3.2-z41fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=free_stream_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/free_stream_controls.sv | grep '^UT:'
done
```

The full-suite commands for 0001 to 0046 are in
[CB-NEXT](cb-next.md#reproduction).
