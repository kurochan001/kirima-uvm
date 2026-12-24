# M3 RAL FIELD-BYTE-LANES — fields with their own bytes on the bus

[日本語](field-byte-lanes.ja.md) · [Patch 0093](../patches/0093-field-byte-lanes.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 18.5.5.16 says that a field is individually accessible when it
fits in the data width of the map and can be accessed without affecting another
field of its register. UVM 2020.3.2 compares whole bus words, so even with an
adapter that supports byte enables it rejects a field that shares the bus word
but no byte with another field (group L047). The official code also has two
errors for the fields that it does access alone: the value that it reads is not
reliable unless the field starts at certain bits of the bus word, and it adds
the number of bus words, not of address units, to the address of a field in a
later word.

In the fix mode, [0093](../patches/0093-field-byte-lanes.patch) accesses a field
alone when it lies in one bus word and shares no byte with another field, and
accesses the whole register when it shares one. The access enables only the
bytes of the field and uses the address of its bus word, and a read takes the
value from the bits of the field. Without the macro the official code is
compiled and each line keeps its number.

## Results on 25 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting with
`fccb8b97`), the default seed and `UVM_NO_DPI`.

The two tests of the group fail with the official release and the
compatible-mode build, and matched their expected output with
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_FIELD_BYTE_LANES`.

In [`ral_bus_controls.sv`](ral_bus_controls.sv), described in
[MEM-BUS-KIND](mem-bus-kind.md), a 32-bit register has field `low` in bits 0 to
7, `left` and `right` in bits 8 to 11 and 12 to 15, and `cross` in bits 18 to
27. The bytes on the bus start as `55667788`, and the mirror has other values in
the top bits. The official release and the compatible-mode build printed the
same lines:

| Access with byte enables | Official release | Fix mode |
|---|---|---|
| `low`, 4-byte bus | whole register | alone, byte 0 |
| `cross`, 4-byte bus | whole register | alone, bytes 2 and 3 |
| `low`, 2-byte bus | whole register, two operations | alone, byte 0 |
| `cross`, 2-byte bus | alone, at address `1`; writes bytes 1 and 2, reads `14` | alone, at address `2`; writes bytes 2 and 3, reads `54` |
| `left` and `right` | whole register | the same |

With an adapter without byte enables, both builds accessed the whole register
for every field. Used alone, the macro gave the same lines for the fields as all
fixes together. The compatible-mode build serves as the reverted change. In
mutations of the fix, ignoring shared bytes changed ten lines, enabling the
whole bus word changed four, counting bus words in the address two, and reading
from the first byte one. Verilator 5.054 printed the same lines as kirimasim for
the official release and the fix-mode build.

### Full suite

On the full suite, with four workers, the default seed, `UVM_NO_DPI` and 900
seconds per test, the compatible-mode build of 0001 to 0093 gave the same
verdicts and reasons as the official release on all 2,829 tests, and the same
whole output on all 2,517 tests that print output. Compared with the fix-mode
build of 0001 to 0088 from [PREDICTOR-TARGET](predictor-target.md#full-suite),
the fix-mode build of 0001 to 0093 changed 15 tests and nothing else, and all 15
now match: the eight of [MAM-POLICY](mam-policy.md), the two each of
[MEM-BUS-KIND](mem-bus-kind.md), [BUS-PARTIAL-BITS](bus-partial-bits.md) and
FIELD-BYTE-LANES, and the one of
[PREDICTOR-BYTE-ENABLES](predictor-byte-enables.md). The build had 2,571
matches, 110 failures and 148 unsupported.

## Limits

- An access of a field alone does not run the hooks of the register or sample
  it, as in the official release. In the fix mode this now applies to more
  fields.
- A field that crosses a bus word and shares no byte follows the official rules.
  The tests and the controls do not cover it, nor fields alone on big-endian
  maps with other fields in the same bus word.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM` to
an absolute path. Start in the repository root. These builds serve the pages
from [MEM-BUS-KIND](mem-bus-kind.md) to FIELD-BYTE-LANES.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "c93$mode" \
    patches/000[1-9]-*.patch patches/00[1-8][0-9]-*.patch patches/009[0-3]-*.patch
done
for top in ral_bus_controls ral_mam_controls; do
  for lib in 2020.3.2 2020.3.2-c93compat 2020.3.2-c93fix; do
    src="$SUITE/third_party/uvm/$lib/src"
    "$KIRIMASIM" --timescale=1ns/1ps --top="$top" "+incdir+$src" -DUVM_NO_DPI \
      "$src/uvm_pkg.sv" "checks/$top.sv" | grep -E '^(UT|DETAIL):'
  done
done
```

For the full suite, `$SUITE/out/a.json` and `$SUITE/out/cap-a` are the official
run and capture from the [setup](../docs/failures.md#reproduction) and
[the C0 checks](compat.md#reproduction), and `$SUITE/out/y88fix.json` the
fix-mode run of 0001 to 0088 from
[PREDICTOR-TARGET](predictor-target.md#reproduction). The runners exit 1 because
failures remain. The comparisons should exit 0.

```sh
cd "$SUITE"
for mode in compat fix; do
  python3 tools/run_with_uvm.py --lock "out/2020.3.2-c93$mode.lock" \
    tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json "out/c93$mode.json"
done
cd "$KIRIMA_UVM"
python3 tools/full_output_uvm.py capture "$SUITE" --lock "$SUITE/out/2020.3.2-c93compat.lock" -- \
  --simulator kirimasim --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-c93compat" -j 4
python3 tools/full_output_uvm.py compare --expect-count 2729 "$SUITE/out/cap-a" "$SUITE/out/cap-c93compat"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/a.json" "$SUITE/out/c93compat.json"
expect=()
for id in $(awk -F, '$1 == "RAL" && $2 ~ /^L(009|047|053|054|115|116|117|138)$/ {print $3}' docs/failures.csv); do
  expect+=(--expect-fix "$id")
done
python3 tools/compare_runs.py --expect-count 2829 "${expect[@]}" \
  "$SUITE/out/y88fix.json" "$SUITE/out/c93fix.json"
```
