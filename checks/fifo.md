# M2 FIFO — a register FIFO after `new`, its writes and its mirror check

[日本語](fifo.ja.md) · [Patch 0004](../patches/0004-reg-fifo-construction.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 18.8 describes `uvm_reg_fifo`, a register that models a FIFO
in the DUT and keeps an abstract FIFO of the values it expects:

- 18.8.3.1: `new` creates a FIFO register with `size` entries of `n_bits` bits.
  The clause lists no `build` method.
- 18.8.5.3: `write` pushes a value to the DUT FIFO. With automatic prediction
  the value is also pushed to the abstract FIFO before `write` returns;
  otherwise it is pushed when a predictor observes the write. A write made by
  `update` does not push again.
- 18.8.5.1: `get` returns the front of the abstract FIFO and is used to find
  the expected value of a mirror.

UVM 2020.3.2 differs in three ways:

1. The register's only field is created in `build`, which the standard does
   not list. A FIFO that is only constructed and configured has no field, and
   its first access stops the run on a null handle.
2. `uvm_reg::write` calls `set` with the written value before the bus
   transfer. The FIFO's `set` pushes the value to the abstract FIFO and counts
   it as a preload waiting for `update`. `pre_write` then reports
   `Needs Update`, and the write never reaches the bus. The rejected value
   stays in the abstract FIFO as a preload, and the next `update` writes it.
   Each write made by `update` pushes again, so `update` writes extra values
   until the abstract FIFO is full.
3. A mirror with `UVM_CHECK` compares the value read with the field, which
   holds the last value written or read, instead of the front of the abstract
   FIFO.

In the fix mode, [0004](../patches/0004-reg-fifo-construction.patch) changes
`uvm_reg_fifo` only:

1. `new` creates and configures the field as `build` does. `build` creates it
   only if it does not exist yet, so existing code that calls `build` still
   has one field.
2. `write` marks its own process before calling `uvm_reg::write`. When the
   `set` call of that write arrives, the FIFO sets the field and returns
   without pushing or counting a preload. The prediction of the write pushes
   the value, or the calling `update` already did. The mark is kept per
   process because `uvm_reg::write` can wait for the register's lock before its
   `set` while another process calls `set`.
3. `get_mirrored_value` returns the front of the abstract FIFO when it is not
   empty, so a checked mirror compares the value read with it.

Without the macro the official code is compiled and each line keeps its
number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

On the official release all 12 tests of the FIFO task stop on the missing
field. With `KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_FIFO`, 11 of them matched
their expectations. Five more failing cases build a FIFO with `build`: four
in the RAL task (groups L055 and L056) and one interpretation case in the READ
task (I031). Three of the RAL cases and the READ case also matched. The READ
case follows 18.8.5.1, which names `get` as the source of the expected value.

The two tests that still fail, one FIFO and one RAL, create a
`uvm_reg_predictor` during the run phase. The official `uvm_component`
constructor stops them with `ILLCRT` before the observation step, in both
modes. Up to that step the fix-mode output matched the expectation.

Of the 31 suite tests that use `uvm_reg_fifo` or its fixtures, 14 matched on
the official release and 29 in the fix mode, including all 14. The
compatible-mode build printed the same `UT:` lines as the official release
for all 31.

[`fifo_controls.sv`](fifo_controls.sv) drives a two-entry, 8-bit FIFO through
a driver that models the DUT FIFO, with automatic prediction. It calls
`build` after `new`, as the official release requires.

| Step | Official, and compatible mode | Fix mode |
|---|---|---|
| Fields after `new`, after `build` | 0, 1 | 1, 1 |
| `write 11`, `write 22` | Not sent, `Needs Update`; abstract `[11 22]` | Sent; DUT and abstract `[11 22]` |
| `write 33` to the full FIFO | `Needs Update` | `FIFO Full` |
| `read`, then a matching checked `mirror` | Reads `ee` from the empty DUT; `MIRROR_MISMATCH` twice | Reads `11`; no report |
| `set 44`, `update` | DUT `[44 44]` | DUT `[44]` |
| `write 55` | `FIFO Full` | Sent; DUT `[44 55]` |
| Mismatching checked `mirror`, then `get_mirrored_value` | `99`, the value read | `55`, the front of the abstract FIFO |
| `set 33`, `write 66`, `update` | `write 66` rejected; `update` writes `33 66` | `write 66` rejected; `update` writes `33` |
| `write 11`; a second `write 22` waits for the lock while another process calls `set 77` | Both writes rejected | `write 11` sent; abstract `[77 11]`; `write 22` rejected with `Needs Update` |

Both rejected writes in the fix mode follow the official rule that a write
while preloaded values wait for `update` is an error. Verilator 5.054 built
the controls with the official release and the fix-mode build and printed
the same `UT:` lines as kirimasim for each.

Two altered fix-mode builds show that the controls see each part of the fix.
A build that keeps one mark for all processes changed the last line to
abstract `[11 22]`. A build without the check in `build` added a second field,
which overlapped the first, and stopped with `BUILDERR`.

On the full suite, the builds of 0001 to 0007 were compared with the
official release and with the fix-mode build of 0001 to 0003
([details](map.md#full-suite)). The compatible-mode build matched the official
release in verdicts, reasons and the whole output. In the fix mode 0004 fixed
the 11 FIFO tests and four FIFO tests in other groups (RAL L055 and L056 and
READ I031). The two predictor tests changed their reason only: they now reach
`ILLCRT` after the FIFO steps.

## Limits

- The field is created in `new`, so a factory override for `uvm_reg_field`
  registered after the FIFO's construction does not apply to it. In the
  official release an override registered before `build` applied.
- `get_mirrored_value` of a `uvm_reg_fifo` now returns the front of the
  abstract FIFO when it is not empty. Code that read it to find the last value
  written or read gets a different value.
- The fix does not change the official error for a write while preloaded
  values wait for `update`, nor the pop of the abstract FIFO on every read.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "f4$mode" \
    patches/0001-field-op-flags.patch patches/0002-field-write-mask.patch \
    patches/0003-run-test-abort-order.patch patches/0004-reg-fifo-construction.patch
done
for lib in 2020.3.2 2020.3.2-f4compat 2020.3.2-f4fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=fifo_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/fifo_controls.sv | grep '^UT:'
done
```

The full-suite commands for patches 0001 to 0007 are in [MAP](map.md#reproduction).
