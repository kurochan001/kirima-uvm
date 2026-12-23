# M2 MASK — individual field writes

[日本語](mask.ja.md) · [Patch 0002](../patches/0002-field-write-mask.patch) · [M1](README.md) · [Visual guide](../docs/verification-guide.md)

## What changed

In the [pinned test](https://github.com/kurochan001/kirimasim-uvm-tests/blob/c033dfd97fdb4ce859d51c1c594e62e55d55aff4/tests/u18/test_rtl_field_frontdoor_write_preserves_unmodeled_byte.sv),
a byte-enable adapter writes `0x43` to the only modeled field, bits 15 through 8
of a little-endian 16-bit register. The RTL starts at `0xAB5D`. The mirror
correctly reports `0x43` even when the bus destroys the low byte. This is why
we check the physical write mask and full readback independently of the mirror
(IEEE 1800.2-2020, 18.5.5.9 and 18.5.5.16).

In `uvm_reg_map::do_bus_access` the old enable stream included alignment
padding. For field writes, 0002 skips `byte_offset + floor(bit_shift / 8)`
bytes and enables `ceil(((bit_shift % 8) + n_bits) / 8)` bytes. For a partial
final byte it appends zeros to the bit queue before reversing byte order.
With only the enable change, writing `0x43` to bits 11 through 4 gave `0x4030`
on kirimasim. Completing the last byte gives `0x0430`.

This operates on whole bytes. Other bits in an enabled byte can change.
Address generation, beat splitting, endianness, reads and whole-register
and memory writes are unchanged. Removing 0002 restored the M1 tree byte for byte.

## Simulation on 21 December 2026

Both kirimasim 0.7.0 and Verilator 5.054 ran the pinned test with real
Accellera UVM 2020.3.2 and the indicated patches, default seed and `UVM_NO_DPI`.
Each run issued one write and one read, both successful. The field mirror
started at `0xC7` and held `0x43` after each operation.

| Patches | Bus byte enables | High byte driven | Full readback |
|---|---|---|---|
| 0001 | 11 | 43 | 4300 |
| 0001 + 0002 | 10 | 43 | 435D |

[Seven controls](field_write_controls.py) use temporary copies of that test
with zero field reset and varied width, position and payload. The DUT still
starts at AB5D. Masks below are binary, data are hexadecimal. The controls
also check eligibility, high byte, operation counts, status and both mirror
samples. Two passed before and all seven passed after on kirimasim.
They are separate from the 2,829 cases.

| Field | Payload | M1 mask / readback | With 0002 |
|---|---|---|---|
| [7:0] | 43 | 01 / AB43 | 01 / AB43 |
| [15:8] | 43 | 11 / 4300 | 10 / 435D |
| [15:0] | 43 | 11 / 0043 | 11 / 0043 |
| [7:4] | 03 | 11 / 0030 | 01 / AB30 |
| [15:12] | 03 | 11 / 3000 | 10 / 305D |
| [11:4] | 43 | 01 / AB30 | 11 / 0430 |
| [8:7] | 03 | 11 / 0280 | 11 / 0180 |

## Formal checks

[The model](field_write_mask.sv) compares one arbitrary byte enable with an
independent bit interval intersection. It checks the exact mask, preservation
outside the field's bytes and selection of the incoming byte inside them.
It assumes aligned input data. It does not execute UVM classes or prove data
packing, address mapping, adapter behavior or X/Z handling.

Both [tool revisions](README.md#check-the-model) ran at depth 2 without
assumptions. The assertions apply to widths 1–64 bits. A separate enumeration
of offsets 0–7, shifts 0–63, widths 1–64 and lanes 0–31 agreed with a shifted
bit mask for all 1,048,576 combinations.

| Tool | Assertions | Covers at sample 0 | Old formula |
|---|---|---|---|
| kirimasim-formal (CaDiCaL 3.0.1) | 3 BOUNDED_SAFE | 4 COVERED | 3 FAILED |
| kirimasim-formal-native (slang 12.2.0, Z3 5.3.3) | 3 BOUNDED_SAFE | 4 COVERED | 3 FAILED |

We inspected both sets of witnesses for low-byte preservation, high-byte
writing, an exact boundary and a crossing. For the negative control we set
`first_byte = offset` and used `ceil(width / 8)` plus one if
`floor((bit_shift + width) / 8) != floor(width / 8)`. The counterexamples
confirmed both extra enables and missed bytes.

## Full comparison

The [M1 Linux setup](README.md#full-suite) used kirimasim 0.7.0 on x86-64,
the default seed, no DPI and 900 seconds per case. We reran M1 and the
candidate and checked test IDs, input hashes, runner, binary and settings.
The official row reuses the same day’s M1 baseline. The repeated M1 run matched all 2,829 previous results. Only FLAGS and MASK improved over the official release.

| Patches | Match | Fail | Unsupported | Total |
|---|---:|---:|---:|---:|
| Official 2020.3.2 | 2,279 | 380 | 170 | 2,829 |
| 0001 | 2,280 | 379 | 170 | 2,829 |
| 0001 + 0002 | 2,281 | 378 | 170 | 2,829 |

Only `u18/test_rtl_field_frontdoor_write_preserves_unmodeled_byte` moved
from fail to pass relative to M1. The other 2,828 verdicts and recorded
reasons were unchanged, including 17 MAP and 12 ENDIAN failures. The 170
unsupported cases include 61 DPI skips. The [original index](../docs/failures.md)
retains its historical measurements.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and [Linux executable](README.md#full-suite).
Start at the repository root with absolute paths. Skip existing identical
builds and use fresh output paths. Both full runners exit 1 for remaining
failures. Continue to the comparison, which should exit 0. The control
script should exit 1 for flags and 0 for aligned. The aligned UVM content
SHA-256 was `3c238226d8e28cbf1aac2e29ac70ad7125d5ed73dd3b62de38542d563e65c6ce` with the
[earlier patches](https://github.com/kurochan001/kirima-uvm/tree/c30fd19/patches), which added lines. With the
current fix-mode patches it is `e48ad21d60669e2b528cbadacddd23bb59a745dfbc57d532bbd66317583a85d0`; see the [C0 comparison](compat.md).

```sh
mkdir -p out
kirimasim-formal field_write_mask 2 checks/field_write_mask.sv out/mask-fork
kirimasim-formal-native field_write_mask 2 checks/field_write_mask.sv out/mask-native
python3 tools/prepare_build.py --mode fix --fix FLAGS "$SUITE" flags patches/0001-field-op-flags.patch
python3 tools/prepare_build.py --mode fix "$SUITE" aligned patches/0001-field-op-flags.patch patches/0002-field-write-mask.patch

top=test_rtl_field_frontdoor_write_preserves_unmodeled_byte
for tag in flags aligned; do
  src="$SUITE/third_party/uvm/2020.3.2-$tag/src"
  python3 checks/field_write_controls.py "$SUITE" "$src" --kirimasim "$KIRIMASIM"
  verilator --binary -j 2 --output-groups 16 -CFLAGS -std=c++20 --timescale 1ns/1ps \
    --top-module "$top" "+incdir+$src" -DUVM_NO_DPI "$src/uvm_pkg.sv" \
    "$SUITE/tests/u18/$top.sv" --Mdir "out/obj-$tag" -MAKEFLAGS 'OPT_FAST=-O0 OPT_SLOW=-O0'
  "out/obj-$tag/V$top"
done

cd "$SUITE"
python3 tools/run_with_uvm.py --lock out/2020.3.2-flags.lock \
  tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json out/flags-m2.json
python3 tools/run_with_uvm.py --lock out/2020.3.2-aligned.lock \
  tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 5 --timeout 900 --json out/aligned-m2.json
cd "$KIRIMA_UVM"
python3 tools/compare_runs.py --expect-count 2829 \
  --expect-fix u18/test_rtl_field_frontdoor_write_preserves_unmodeled_byte \
  "$SUITE/out/flags-m2.json" "$SUITE/out/aligned-m2.json"
```
