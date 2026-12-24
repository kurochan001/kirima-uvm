# M3 CORE PHASE-FIND — find on the node of the phase looked up

[日本語](phase-find.ja.md) · [Patch 0050](../patches/0050-phase-find-own-node.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 9.3.1.4.4 says that `uvm_phase::find` locates the phase node
with the given phase implementation and returns its handle. When `find` is
called on a node with the implementation of that node, UVM 2020.3.2 returns
the implementation instead of the node (group L077).

In the fix mode, [0050](../patches/0050-phase-find-own-node.patch) makes
`find` return the node it was called on in that case. Lookups through a
schedule or a domain, which have no implementation of their own, and lookups
of other phases are unchanged. Without the macro the official code is
compiled and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The test of the group fails with the official release and the
compatible-mode build, and matched its expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_PHASE_FIND`. The other 260 suite
tests that look phases up gave the same results with the builds of 0001 to
0050 in both modes, apart from the four tests that 0048 and 0049 change.

[`phase_find_controls.sv`](phase_find_controls.sv) builds a schedule with the
build and connect phases, and looks phases up through the schedule, its
build node and the run node of the common domain. The official release and
the compatible-mode build printed the same lines:

| Lookup | Official release | Fix mode |
|---|---|---|
| Build implementation through the schedule | the build node | the same |
| Build implementation through the build node | the build implementation | the build node |
| Build node through itself | the build node | the same |
| Connect implementation through the build node, and build through the connect node | the other node | the same |
| Run implementation through the build node of the separate schedule | null | the same |
| Run implementation through the common domain | the run node | the same |
| Run implementation through the run node | the run implementation | the run node |

The change is one returned handle, and the compatible-mode build compiles
the official one, so it serves as the reverted change.

Verilator 5.054 printed the same lines as kirimasim for the official release
and the fix-mode build.

The full-suite results for 0001 to 0051 are in
[PHASE-WAIT](phase-wait.md#full-suite).

## Limits

- Code that called `find` on a node with its own implementation and used the
  result as an implementation now gets the node.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "k50$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-9]-*.patch \
    patches/003[0-9]-*.patch patches/004[0-9]-*.patch patches/0050-*.patch
done
for lib in 2020.3.2 2020.3.2-k50compat 2020.3.2-k50fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=phase_find_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/phase_find_controls.sv | grep '^UT:'
done
```

The full-suite commands for 0001 to 0051 are in
[PHASE-WAIT](phase-wait.md#reproduction).
