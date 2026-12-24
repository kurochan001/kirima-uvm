# M3 CORE TLM2-PT-BW — the backward path through nested passthrough initiator sockets

[日本語](tlm2-pt-bw.ja.md) · [Patch 0054](../patches/0054-tlm2-nested-passthrough-backward.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 12.3.5.5 says that a nonblocking passthrough initiator
socket has a backward export, and 12.3.5.5.4 lets it connect to another
passthrough initiator socket. A backward call comes from the target and
reaches the outer socket first, so the export of the outer socket has to lead
to the export of the inner one. When the inner socket connects to the outer
one, UVM 2020.3.2 connects the two exports the other way. The export of the
outer socket stays unbound, the connection check reports errors, and the
backward path does not reach the initiator (group L085).

In the fix mode, [0054](../patches/0054-tlm2-nested-passthrough-backward.patch)
connects the export of the outer socket, the provider, to the export of the
inner one, as the nonblocking initiator socket already does with its
backward imp. Other connections are unchanged. Without the macro the
official code is compiled and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The test of the group fails with the official release and the
compatible-mode build, and matched its expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_TLM2_PT_BW`. The other 211 suite
tests that use TLM2 sockets or payloads gave the same results with the builds
of 0001 to 0054 in both modes.

[`tlm2_pt_bw_controls.sv`](tlm2_pt_bw_controls.sv) connects one initiator to
its target through one passthrough shell, and another through an inner shell
inside an outer one. A report catcher counts the connection errors so that
the run goes on. Each initiator sends one request forward, and each target,
if its backward port reaches an implementation, sends one response back. The
official release and the compatible-mode build printed the same lines:

| Observation | Official release | Fix mode |
|---|---|---|
| Connection errors | the backward export of the outer socket and the backward port of the second target | none |
| One shell: forward calls, implementations the backward port reaches, backward calls | 1, 1, 1 | the same |
| Nested shells: the same | 1, 0, 0 | 1, 1, 1 |

The change is one connection, and the compatible-mode build compiles the
official one, so it serves as the reverted change.
Verilator 5.054 printed the same lines as kirimasim for the official release
and the fix-mode build.

The full-suite results for 0001 to 0058 are in
[FINISH-ITEM-CALLS](finish-item-calls.md#full-suite).

## Limits

- Code that worked around the official wiring by connecting the outer export
  itself would now connect it twice.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "o54$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-9]-*.patch patches/004[0-9]-*.patch patches/005[0-4]-*.patch
done
for lib in 2020.3.2 2020.3.2-o54compat 2020.3.2-o54fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=tlm2_pt_bw_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/tlm2_pt_bw_controls.sv | grep '^UT:'
done
```

The full-suite commands for 0001 to 0058 are in
[FINISH-ITEM-CALLS](finish-item-calls.md#reproduction).
