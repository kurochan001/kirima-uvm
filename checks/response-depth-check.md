# M3 SEQ RESPONSE-DEPTH-CHECK — a response queue depth below the queued responses

[日本語](response-depth-check.ja.md) · [Patch 0061](../patches/0061-response-depth-check.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 14.2.7.7 says that `set_response_queue_depth` generates an
error when the new maximum depth is less than the number of responses in the
queue, and that a depth of -1 means an unbounded queue without checking. UVM
2020.3.2 only assigns the depth (group L041).

In the fix mode, [0061](../patches/0061-response-depth-check.patch) makes
`set_response_queue_depth` report that case with `UVM_ERROR`. The id is the
full name of the sequence, as for the overflow error of the queue. The
function then assigns the depth and keeps the queued responses, as before.
Without the macro the official code is compiled and each line keeps its
number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The two tests of the group fail with the official release and the
compatible-mode build. With `KIRIMA_UVM_FIX_ALL` or
`KIRIMA_UVM_FIX_RESPONSE_DEPTH_CHECK` they print their expected lines, but
they still fail, because the suite does not declare the error that they
expect, as for the two tests of [ROOT-GUARD](root-guard.md).

[`response_queue_controls.sv`](response_queue_controls.sv), described in
[RESPONSE-REPORT-DEFAULT](response-report-default.md), then gives a sequence
three responses at depth 8 and changes the depth. The official release and
the compatible-mode build printed the same lines:

| Step, with 3 responses queued | Official release | Fix mode |
|---|---|---|
| Depth 2 | no error | 1 error |
| Depth 3 or 4 | no error | the same |
| Depth -1 | no error | the same |
| Depth 0 after `clear_response_queue` | no error | the same |

All three responses stayed in the queue in both builds until it was cleared.
The compatible-mode build serves as the reverted change. Two mutations of the
fix mode were caught: with `<=` in place of `<`, depth 3 and depth 0 on the
empty queue reported errors; and without the exception for -1, depth -1
reported one. Verilator 5.054 printed the same lines as kirimasim for the
official release and the fix-mode build.

The full-suite results for 0001 to 0067 are in
[TRY-NEXT-RESET](try-next-reset.md#full-suite).

## Limits

- The message has no id of its own, so filters for the overflow error of a
  sequence also apply to it.

## Reproduction

Prepare the builds as in [TRY-NEXT-RESET](try-next-reset.md#reproduction).

```sh
for lib in 2020.3.2 2020.3.2-v67compat 2020.3.2-v67fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=response_queue_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/response_queue_controls.sv | grep '^UT:'
done
```
