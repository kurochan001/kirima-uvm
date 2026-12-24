# M3 CORE FIFO-PEEK — the get analysis port of a fifo

[日本語](fifo-peek.ja.md) · [Patch 0042](../patches/0042-fifo-peek-get-ap.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 12.2.8.1.6 says that the transactions passed through `get`,
`try_get`, `peek` or `try_peek` of `uvm_tlm_fifo` are written to `get_ap`.
UVM 2020.3.2 writes them for `get` and `try_get` only (group L037).

In the fix mode, [0042](../patches/0042-fifo-peek-get-ap.patch) makes `peek`
write each transaction it returns to `get_ap`, and `try_peek` write it when
it succeeds. Subscribers of `get_ap` therefore see a transaction once for each
peek and again when it is got. Without the macro the official code is
compiled and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The two tests of the group fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_FIFO_PEEK`. The other 57 suite tests
that use TLM fifos or `get_ap` gave the same results with the builds of 0001
to 0042 in both modes.

[`fifo_peek_controls.sv`](fifo_peek_controls.sv) connects `get_ap` of a fifo
to an analysis fifo that keeps every transaction written to it. It calls
`peek`, `try_peek`, `get` and `try_get` in turn, then `try_peek` on the empty
fifo and a `peek` that waits for a later put. After each step it prints the
transactions written to `get_ap` and the entries left in the fifo. The
official release and the compatible-mode build printed the same lines:

| Step | Official release | Fix mode |
|---|---|---|
| `peek` of 11 | nothing written, 2 left | 11 written, 2 left |
| `try_peek` of 11 | nothing written, 2 left | 11 written, 2 left |
| `get` of 11 | 11 written, 1 left | the same |
| `try_get` of 22 | 22 written, 0 left | the same |
| `try_peek` on the empty fifo | fails, nothing written | the same |
| `peek` that waits for 33 | returns at 5 ns, nothing written | returns at 5 ns, 33 written |

A mutation that wrote to `put_ap` instead wrote nothing to `get_ap` in the
three peeks.

Verilator 5.054 printed the same lines as kirimasim for the official release
and the fix-mode build.

The full-suite results for 0001 to 0046 are in
[CB-NEXT](cb-next.md#full-suite).

## Limits

- Code that counts the transactions on `get_ap` sees one more for each
  successful peek in the fix mode.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "a42$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-9]-*.patch patches/004[0-2]-*.patch
done
for lib in 2020.3.2 2020.3.2-a42compat 2020.3.2-a42fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=fifo_peek_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/fifo_peek_controls.sv | grep '^UT:'
done
```

The full-suite commands for 0001 to 0046 are in
[CB-NEXT](cb-next.md#reproduction).
