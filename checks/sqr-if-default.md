# M3 BUILD SQR-IF-DEFAULT — the default item type of `uvm_sqr_if_base`

[日本語](sqr-if-default.ja.md) · [Patch 0015](../patches/0015-sequencer-interface-default.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 15.2.1.1 declares `uvm_sqr_if_base #(type T1 =
uvm_sequence_item, T2 = T1)` and requires both types to derive from
`uvm_sequence_item`. UVM 2020.3.2 declares `T1 = uvm_object`, so
`uvm_sqr_if_base` with no parameters is a different type from the sequence
item interface, and a class derived from it cannot be used as one (group
L093).

In the fix mode, [0015](../patches/0015-sequencer-interface-default.patch)
makes the default `uvm_sequence_item`. Declarations that give `T1` are
unaffected; all the declarations in the official release give it. Without
the macro the official code is compiled and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The test of the group fails to compile with the official release and the
compatible-mode build, and matched its expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_SQR_IF_DEFAULT`. The other 11 suite
tests that name `uvm_sqr_if_base` printed the same output in both modes; one
of them, on `wait_for_sequences`, also fails with the official release.

[`sqr_if_default_controls.sv`](sqr_if_default_controls.sv) derives a provider
from `uvm_sqr_if_base` with no parameters, views it as
`uvm_sqr_if_base #(uvm_sequence_item, uvm_sequence_item)` and takes an item
through that view. Built with `-DSQR_IF_OFFICIAL` it gives
`uvm_sequence_item` as `T1`. The official release and the compatible-mode
build with the define, and the fix-mode build both ways, printed the same
lines:

| Step | Result |
|---|---|
| Type of the interface | `uvm_sqr_if_base#(uvm_sequence_item,uvm_sequence_item)` |
| View the provider as the item interface | Succeeds; an item is available |
| Take the item | It is the item put in; none is left |

With the official default and no define, the control does not compile: the
item argument of `get_next_item` differs from `uvm_object`, and the provider
cannot be viewed as the item interface.

Verilator 5.054 printed the same lines for the official release with the
define and for the fix-mode build without it. It writes the type name in its
own form, with `class` before each class name.

The full-suite results for 0001 to 0017 are in
[PREDICTOR-NAME](predictor-name.md#full-suite).

## Limits

- Code that used `uvm_sqr_if_base` with no parameters for items that are
  not sequence items no longer compiles in the fix mode. The standard does
  not allow such items.
- The test of group L088 expects the bidirectional ports to default `RSP`
  to `int`, as 12.2.3.3 declares, and also expects the slave ports to
  extend `uvm_port_base #(uvm_tlm_if_base #(REQ, RSP))`, as the summary in
  that clause reads. The slave ports of the official release use
  `uvm_tlm_if_base #(RSP, REQ)`, because a slave puts responses and gets
  requests. Changing the default alone does not pass the test and would
  break declarations that give only `REQ`, so we left the group for a
  reading of the clause.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "x15$mode" \
    patches/000[1-9]-*.patch patches/001[0-5]-*.patch
done
for run in 2020.3.2:-DSQR_IF_OFFICIAL 2020.3.2-x15compat:-DSQR_IF_OFFICIAL \
    2020.3.2-x15fix:-DSQR_IF_OFFICIAL 2020.3.2-x15fix:-DNONE; do
  src="$SUITE/third_party/uvm/${run%%:*}/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=sqr_if_default_controls "+incdir+$src" \
    -DUVM_NO_DPI "${run#*:}" "$src/uvm_pkg.sv" checks/sqr_if_default_controls.sv |
    grep '^UT:'
done
```

The full-suite commands for 0001 to 0017 are in
[PREDICTOR-NAME](predictor-name.md#reproduction).
