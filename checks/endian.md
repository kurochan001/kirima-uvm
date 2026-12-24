# M2 ENDIAN — big-endian data and the order of read data

[日本語](endian.ja.md) · [Patch 0008](../patches/0008-big-endian-data.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 17.2.2.4 says that a big-endian map puts the most
significant bytes first in consecutive addresses. 19.1.2 says that when the
bus is narrower than the register or memory location, the data of each bus
operation is the portion of the value transferred in that cycle, and that
when one cycle is enough the data is the same as the value. The adapter takes
the endianness of the bus into account.

UVM 2020.3.2 differs in three ways on a big-endian map:

1. `perform_accesses` reverses the bytes of the whole 64-bit data word before
   `reg2bus` and after `bus2reg`. An operation narrower than 64 bits carries
   zeros, and a read returns zeros. On an 8-byte bus the adapter receives the
   value with its bytes reversed.
2. An order policy reorders the operations in place, and a read assembles the
   value in the new order. The operations of a big-endian access start at the
   highest address, so a policy that sorts them by address reverses the value.
3. An individual field access skips the bus words below the field, counted
   from the address of the register. On a big-endian map those words are at
   the highest addresses, so the access reaches another field.

In the fix mode, [0008](../patches/0008-big-endian-data.patch) changes
`uvm_reg_map` only:

1. The data is not reversed.
2. After the operations have run, they are put back in the order in which
   they were made, so a read is assembled in the order of the addresses. This
   also holds for a little-endian map. When a policy changes or drops an
   operation, the official order is kept.
3. On a big-endian map, a field access counts its bus words from the lowest
   address.

Without the macro the official code is compiled and each line keeps its
number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

All 12 tests of the ENDIAN task fail on the official release. With
`KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_ENDIAN` all 12 matched their
expectations. We ran the 36 suite tests that use a big-endian map or an order
policy, directly or through a helper, with patches 0001 to 0007 and with 0008
added. The compatible-mode builds printed the same lines for all 36. In the
fix mode 17 changed, each from fail to pass: the 12 ENDIAN tests, the four
single-operation tests on a 64-bit big-endian bus (group I003) and one RAL
test in which a little-endian read is reordered by a policy (group L127). The
other 19 printed the same lines.

The suite lists the four I003 tests as a question of interpretation. 19.1.2
says that the data of an operation that transfers the whole value in one
cycle is the value itself, and the ENDIAN tests expect unreversed data on
narrower buses as well. 0008 applies one rule to both; a build without the
macro keeps the official data.

[`endian_controls.sv`](endian_controls.sv) writes each register and reads it
back. Its driver keeps one data word per bus address, so the table shows the
data as the map passed it to the adapter. Registers start at `'h120`.

| Case | Official, and compatible mode | Fix mode |
|---|---|---|
| 64-bit register, 4-byte little-endian bus | `'h120` holds `e5f60718` and `'h124` holds `a1b2c3d4`; read back | Same |
| 64-bit register, 4-byte big-endian bus | Both operations carry 0; reads 0 | `'h120` holds `a1b2c3d4` and `'h124` holds `e5f60718`; read back |
| 64-bit register, 8-byte big-endian bus | One operation with `1807f6e5d4c3b2a1`; read back | One operation with `a1b2c3d4e5f60718`; read back |
| Two byte fields, 1-byte little-endian bus, write `6c` to the upper field | `'h121` holds `6c`; the register reads `6c00` | Same |
| Two byte fields, 1-byte big-endian bus, the same write | `'h121` written with 0; the register reads 0 | `'h120` holds `6c`; the register reads `6c00`; the lower field is read at `'h121` |
| Two 32-bit fields, 4-byte little-endian bus, write the upper field | Written at `'h121` (see the limits); the register reads 0 | Same |
| Two 32-bit fields, 4-byte big-endian bus, the same write | Written at `'h121` with 0; the register reads 0 | Written at `'h120`; the register reads `1122334400000000`; the lower field is read at `'h121` |
| 32-bit register, 1-byte little-endian bus, operations sorted by address | `78 56 34 12` from `'h120`; read back | Same |
| 32-bit register, 1-byte big-endian bus, operations sorted by address | All four operations carry 0; reads 0 | `12 34 56 78` from `'h120`; read back |

Three altered fix-mode builds show that the controls see each part of the
fix. With the data reversed again, the 4-byte big-endian register read 0.
Without restoring the order, the sorted big-endian read returned `78563412`.
Without counting field words from the other end, the big-endian byte field
was written at `'h121`. Verilator 5.054 built the controls with the official
release and the fix-mode build and printed the same `UT:` lines as kirimasim
for each.

### Full suite

On the full suite, with four workers, the default seed, `UVM_NO_DPI` and 900
seconds per test, the compatible-mode build of 0001 to 0008 gave the same
verdicts and reasons as the official release on all 2,829 tests, and the same
whole output on all 2,517 tests that print output. Compared with the fix-mode
build of 0001 to 0007 from [MAP](map.md#full-suite), the fix-mode build fixed
the same 17 tests as above and changed no other verdict or reason: 2,370
matches, 325 failures and 134 unsupported. The MASK and MAP tests, which
share `uvm_reg_map.svh`, kept their verdicts.

## Limits

- An adapter written for the official release on a 64-bit big-endian bus may
  reverse the data again. It sends reversed data in the fix mode.
- On a byte-addressed map with a bus wider than one byte, the official
  release adds the number of skipped bus words to the address in address
  units. A field in the second word of a 64-bit register on a 4-byte bus is
  written at `'h21` from the register instead of `'h24`, on both
  endiannesses. 0008 counts the words from the other end on a big-endian map
  but keeps this unit, so the same fields are affected. No test of the ENDIAN
  task covers it. [FIELD-BYTE-LANES](field-byte-lanes.md) corrects the unit.
- `UVM_LITTLE_FIFO` and `UVM_BIG_FIFO` are unchanged.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "n8$mode" patches/000[1-8]-*.patch
done
for lib in 2020.3.2 2020.3.2-n8compat 2020.3.2-n8fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=endian_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/endian_controls.sv | grep '^UT:'
done
```

For the full suite, `$SUITE/out/a.json` and `$SUITE/out/cap-a` are the
official run and capture from the [setup](../docs/failures.md#reproduction)
and [the C0 checks](compat.md#reproduction), and `$SUITE/out/m7fix.json` the
fix-mode run of 0001 to 0007 from [MAP](map.md#reproduction). The runners
exit 1 because failures remain. The comparisons should exit 0.

```sh
cd "$SUITE"
for mode in compat fix; do
  python3 tools/run_with_uvm.py --lock "out/2020.3.2-n8$mode.lock" \
    tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json "out/n8$mode.json"
done
cd "$KIRIMA_UVM"
python3 tools/full_output_uvm.py capture "$SUITE" --lock "$SUITE/out/2020.3.2-n8compat.lock" -- \
  --simulator kirimasim --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-n8compat" -j 4
python3 tools/full_output_uvm.py compare --expect-count 2729 "$SUITE/out/cap-a" "$SUITE/out/cap-n8compat"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/a.json" "$SUITE/out/n8compat.json"
expect=()
for id in $(awk -F, '$1 == "ENDIAN" || $2 == "I003" {print $3}' docs/failures.csv) \
    u18/test_reg_order_policy_little_endian_read_uses_requested_bus_order; do
  expect+=(--expect-fix "$id")
done
python3 tools/compare_runs.py --expect-count 2829 "${expect[@]}" \
  "$SUITE/out/m7fix.json" "$SUITE/out/n8fix.json"
```
