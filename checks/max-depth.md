# M3 RECORD MAX-DEPTH — printing below the maximum depth

[日本語](max-depth.ja.md) · [Patch 0023](../patches/0023-printer-depth-above-maximum.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 16.2.5.10 says that a printer prints an object whose scope
depth exceeds the maximum depth as if the recursion policy were
`UVM_REFERENCE`, and 16.1.3.4 defines the depth as that of the stack of
active objects. UVM 2020.3.2 prints the object as a reference only when the
depth equals the maximum. An object printed while the depth is already above
the maximum, for example after the caller pushed active objects, is printed
in full (group L103).

In the fix mode, [0023](../patches/0023-printer-depth-above-maximum.patch)
prints the object as a reference when the maximum is not negative and the
depth is equal to it or above it. Nested printing, where the depth grows by
one, reaches the maximum by being equal to it and is unchanged. Without the
macro the official code is compiled and each line keeps its number. The
patch goes after [0018](root-name.md) and [0019](radix-enabled.md), which
change the same file.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The test of the group fails with the official release and the
compatible-mode build, where the object is printed in full with limits 0
and 1 at depth 2, and matched its expected output with `KIRIMA_UVM_FIX_ALL`
or `KIRIMA_UVM_FIX_MAX_DEPTH`. Apart from the tests of
[ACTIVE-POLICY](active-policy.md) and [ROOT-NAME](root-name.md), the other
40 suite tests that print objects or push active objects gave the same
results with the builds of 0001 to 0023 in both modes.

[`max_depth_controls.sv`](max_depth_controls.sv) prints a chain of three
objects with a line printer and maximum depths -1, 0, 1, 2 and 3. It then
pushes two active objects and prints the chain with a maximum of 1, which is
below the depth, and with a maximum of 3. Built with `-DMAX_DEPTH_OFFICIAL`
it sets the recursion policy to `UVM_REFERENCE` for the print with a maximum
of 1 instead. The official release and the compatible-mode build with the
define, and the fix-mode build both ways, printed the same lines:

| Print | Output |
|---|---|
| Maximum -1 or 3 | `o: { v: 'd1  m: { v: 'd2  l: { v: 'd3  } } }` |
| Maximum 0 | `o: -` |
| Maximum 1 | `o: { v: 'd1  m: -  }` |
| Maximum 2 | `o: { v: 'd1  m: { v: 'd2  l: -  } }` |
| Depth 2, maximum 1 | `o: -` |
| Depth 2, maximum 3 | `o: { v: 'd1  m: -  }` |

The depth was still 2 after each of the last two prints. The official
release without the define prints the whole chain at depth 2 with a maximum
of 1. Each of two mutations changed the output: keeping the official check
in the fix mode printed the whole chain there, and a check for a depth
strictly above the maximum printed one more level with each maximum from 0
to 2 and with a maximum of 3 at depth 2.

Verilator 5.054 printed the same lines as kirimasim for the official
release with the define, for the fix-mode build without it and for the
official release without it.

The full-suite results for 0001 to 0025 are in
[PACK-SIZE](pack-size.md#full-suite).

## Limits

- Code that pushed active objects before printing and relied on the full
  output gets a reference in the fix mode when the depth is at or above the
  maximum.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "g23$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-3]-*.patch
done
for run in 2020.3.2:-DMAX_DEPTH_OFFICIAL 2020.3.2-g23compat:-DMAX_DEPTH_OFFICIAL \
    2020.3.2-g23fix:-DMAX_DEPTH_OFFICIAL 2020.3.2-g23fix:-DNONE; do
  src="$SUITE/third_party/uvm/${run%%:*}/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=max_depth_controls "+incdir+$src" -DUVM_NO_DPI \
    "${run#*:}" "$src/uvm_pkg.sv" checks/max_depth_controls.sv | grep '^UT:'
done
```

The full-suite commands for 0001 to 0025 are in
[PACK-SIZE](pack-size.md#reproduction).
