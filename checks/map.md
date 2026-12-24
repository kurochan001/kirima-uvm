# M2 MAP — address translation and the effective bus width

[日本語](map.ja.md) · [Patch 0007](../patches/0007-map-effective-width.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 describes two parts of `uvm_reg_map` that work together:

- 18.2.4.5: `get_n_bytes(UVM_HIER)` returns the effective bus width, the
  narrowest bus width from the map to the root map. Each bus access is limited
  to this width.
- 18.2.4.16: `get_physical_addresses` lists the addresses that must be
  accessed for `n_bytes` bytes, in the address units of the root map, and
  returns the number of bytes of valid data in each access. A memory location
  is given by the base address of the memory and the index of the location.

UVM 2020.3.2 differs in four ways:

1. `get_physical_addresses_to_map` returns nothing in the branch that computes
   the addresses, so `get_physical_addresses` returns 0.
2. The effective width of a map is the return value of that function for its
   registers and memories, and falls back to the map's own width. A child map
   that is wider than its root map therefore reports its own width.
3. The map that computes the addresses splits the transfer by its own width.
   A bus access goes through the root map, so a child map narrower than its
   root gets one address per root word, while the bus access uses the child's
   width. A 32-bit register in a 2-byte child map under a 4-byte root map is
   written with one 16-bit operation, and its upper half is lost.
4. `get_physical_addresses` has no memory argument. With a nonzero index the
   root map adds the index unscaled, and a child map dereferences the null
   memory handle and stops the run.

In the fix mode, [0007](../patches/0007-map-effective-width.patch) changes
`uvm_reg_map` only:

1. `get_n_bytes(UVM_HIER)` returns the narrowest width on the path to the root
   map, also for a map without registers.
2. A translation splits the transfer by the narrowest width on the path of the
   map it starts from. A child map passes that width to its parent with the
   translation. The function returns the width.
3. Without a memory handle, `n_bytes` is the size of one location, as for a
   memory: an index moves by `n_bytes` if `n_bytes` is at least one address
   unit, and by one unit otherwise.

Bus accesses use both: they take their addresses from the translation and
their width from `get_n_bytes`. Without the macro the official code is
compiled and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

All 17 tests of the MAP task fail on the official release: 13 print a
transfer of 0 or unscaled addresses, and the four with a child map stop on the
null memory handle. With `KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_MAP`, all 17
matched their expectations. The compatible-mode build printed the same lines
as the official release, including the stop at the same line.

Two RAL cases on the effective width (groups L125 and L128) also matched. Of
58 other suite tests that use submaps, `get_n_bytes` or the translation, two
RAL cases (group L052) still fail but print different lines: their effective
width now matches, and the relation between `get_addr_unit_bytes` and
`get_n_bytes` that they also check no longer holds (see the limits). The
other 54 printed the same lines as without 0007.

[`map_controls.sv`](map_controls.sv) writes `'h11223344` to a 32-bit register
in a child map and reads it back through a byte-addressed DUT model. A second,
empty child map has the child's width.

| Root, child width | Library | Effective width of the register's map and the empty map, transfer | Bus operations | Read back |
|---|---|---|---|---|
| 4, 4 | All | 4 and 4, 4 in the fix mode and 0 otherwise | One 32-bit write and read | `11223344` |
| 2, 4 | Official, and compatible mode | 4 and 4, 0 | A 32-bit write on the 2-byte bus and an empty one | `11223344` |
| 2, 4 | Fix mode | 2 and 2, 2 | Two 16-bit writes and reads, `3344` and `1122` | `11223344` |
| 4, 2 | Official, and compatible mode | 2 and 2, 0 | One 16-bit write and read | `00003344` |
| 4, 2 | Fix mode | 2 and 2, 2 | Two 16-bit writes and reads, `3344` and `1122` | `11223344` |

Two altered fix-mode builds show that the controls see the two parts of the
width fix. Without the narrowest width in `get_n_bytes`, the empty map
reported 4 under the 2-byte root. Without passing the child's width to its
parent, the 2-byte child under the 4-byte root got one address and one
16-bit write again. Verilator 5.054 built the controls with the official
release and the fix-mode build and printed the same `UT:` lines as kirimasim
for each.

### Full suite

On the full suite, with four workers, the default seed, `UVM_NO_DPI` and 900
seconds per test, the compatible-mode build of 0001 to 0007 gave the same
verdicts and reasons as the official release on all 2,829 tests, and the same
whole output on all 2,517 tests that print output. Compared with the fix-mode
build of 0001 to 0003 from [ABORT](abort.md), the fix-mode build fixed 36
tests and changed the reason of four failing tests. No other verdict or
reason changed: 2,353 matches, 342 failures and 134 unsupported.

| Tests fixed | Count | Patch |
|---|---:|---|
| MAP task | 17 | 0007 |
| FIFO task | 11 | [0004](fifo.md) |
| FIFO tests in RAL groups L055 and L056 and READ group I031 | 4 | [0004](fifo.md) |
| RAL groups L125 and L128 on the effective width | 2 | 0007 |
| VIRTUAL task | 1 | [0005](virtual.md) |
| EXCLUDE task | 1 | [0006](exclude.md) |

The four changed reasons are the two RAL cases in group L052 (see the limits)
and the two FIFO tests that now stop at `ILLCRT` after the FIFO steps (see
[FIFO](fifo.md#limits)).

## Limits

- 18.2.4.6 says that `get_addr_unit_bytes` of a word-addressed map returns
  `get_n_bytes`, whose default is `UVM_HIER`. The fix keeps the official unit,
  the map's own width, because the other reading changes the address units of
  every word-addressed child map. Two RAL cases (group L052) expect the
  effective width and still fail.
- The official release warns when a child map is narrower than its parent.
  The fix keeps the warning.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "m7$mode" patches/000[1-7]-*.patch
done
for lib in 2020.3.2 2020.3.2-m7compat 2020.3.2-m7fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=map_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/map_controls.sv | grep '^UT:'
done
```

For the full suite, `$SUITE/out/a.json` and `$SUITE/out/cap-a` are the
official run and capture from the [setup](../docs/failures.md#reproduction)
and [the C0 checks](compat.md#reproduction), and `$SUITE/out/a3fix.json` the
fix-mode run of 0001 to 0003 from [ABORT](abort.md#reproduction). The runners
exit 1 because failures remain. The comparisons should exit 0.

```sh
cd "$SUITE"
for mode in compat fix; do
  python3 tools/run_with_uvm.py --lock "out/2020.3.2-m7$mode.lock" \
    tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json "out/m7$mode.json"
done
cd "$KIRIMA_UVM"
python3 tools/full_output_uvm.py capture "$SUITE" --lock "$SUITE/out/2020.3.2-m7compat.lock" -- \
  --simulator kirimasim --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-m7compat" -j 4
python3 tools/full_output_uvm.py compare --expect-count 2729 "$SUITE/out/cap-a" "$SUITE/out/cap-m7compat"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/a.json" "$SUITE/out/m7compat.json"
expect=()
for id in $(awk -F, '($1 == "MAP" || $1 == "FIFO") && $3 !~ /external_predictor/ {print $3}' docs/failures.csv) \
    u18/test_pinned_fifo_build_control_auto_predicted_transfer \
    u18/test_pinned_fifo_build_control_matching_checked_mirror \
    u18/test_pinned_fifo_build_control_preloaded_update \
    u18/test_pinned_fifo_build_control_repeated_update \
    u18/test_reg_map_byte_addressing_reports_width_before_and_after_lock \
    u18/test_reg_submap_uses_root_base_and_narrowest_bus_width \
    uE/test_builtin_dispatcher_virtual_class_rejects_direct_construction \
    uE/test_combined_access_wrapper_honors_block_exclusion_with_direct_controls; do
  expect+=(--expect-fix "$id")
done
for id in u18/test_map_address_units_distinguish_bytes_and_the_printed_default_effective_word_width \
    u18/test_map_populated_word_addressing_separates_effective_bus_width_from_local_address_units \
    u18/test_pinned_fifo_build_control_external_predictor_observation \
    u18/test_register_fifo_external_predictor_adds_a_write_only_after_observation; do
  expect+=(--expect-reason "$id")
done
python3 tools/compare_runs.py --expect-count 2829 "${expect[@]}" \
  "$SUITE/out/a3fix.json" "$SUITE/out/m7fix.json"
```
