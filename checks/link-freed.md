# M3 RECORD LINK-FREED — links after freeing

[日本語](link-freed.ja.md) · [Patch 0028](../patches/0028-tr-database-link-after-free.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

IEEE 1800.2-2020 16.4.4 says that a link can be established between opening
and freeing a recorder, and that establishing a link after freeing the
recorder shall be an error. 7.2.4 says the same for streams, and 7.2.4.2
says that freeing a stream frees its recorders. UVM 2020.3.2
`uvm_tr_database::establish_link` checks the types and databases of both
sides, but not whether they were freed. It passes a link to a freed recorder
to `do_establish_link` without an error (group L006, six tests). A link to a
freed stream stops it with a null access, because the database of the
stream is no longer set when the method reports that it differs.

In the fix mode, [0028](../patches/0028-tr-database-link-after-free.patch)
reports `UVM/TR_DB/BAD_LINK` as an error and returns without calling
`do_establish_link` when either side is a recorder or stream that is neither
open nor closed, which is how the library marks a freed one. The check comes
before the database checks. Without the macro the official code is compiled
and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The six tests of the group fail with the official release and the
compatible-mode build, where no error is reported, and matched their
expected output with `KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_LINK_FREED`.
The other 66 suite tests that establish links gave the same results with
the builds of 0001 to 0028 in both modes.

[`link_freed_controls.sv`](link_freed_controls.sv) links recorders and
streams of a database that counts the calls of `do_establish_link`. The
official release cannot emulate the fix, so the controls have no define. The
official release and the compatible-mode build printed the same lines. Both
stopped with a null access at the last link. The fix-mode build differed
from them as follows. Each error was a line of its own, naming the link and
the freed side.

| Link | Official release | Fix mode |
|---|---|---|
| Two open recorders | call | call |
| Two open streams | call | call |
| A closed recorder | call | call |
| A freed recorder on either side | call | error |
| A recorder of a freed stream | call | error |
| A flushed recorder | call | error |
| An open recorder and its stream | call | call |
| A freed stream | null access | error |

The fix-mode build printed no `NO_CFG` warnings. The official release
printed four, because it asks freed recorders and streams for their stream
and database. Each of two mutations changed the output: checking only the
right side missed the freed left sides, and checking only whether a
recorder is open reported the closed recorder as freed.

Verilator 5.054 printed the same lines as kirimasim for the official release
and the fix-mode build, and stopped the official release at the same link
with a null pointer dereference.

### Full suite

On the full suite, with four workers, the default seed, `UVM_NO_DPI` and 900
seconds per test, the compatible-mode build of 0001 to 0028 gave the same
verdicts and reasons as the official release on all 2,829 tests, and the same
whole output on all 2,517 tests that print output. Compared with the
fix-mode build of 0001 to 0025 from [PACK-SIZE](pack-size.md#full-suite), the
fix-mode build of 0001 to 0028 changed 11 tests and nothing else: the two
tests of [RECORD-INT](record-int.md), the three of [SHALLOW](shallow.md) and
the six of LINK-FREED now match. It had 2,430 matches, 251 failures and 148
unsupported.

## Limits

- A recorder or stream that was never opened is neither open nor closed
  either, so the fix mode reports a link to it as an error too. The library
  gives recorders and streams only through `open_recorder` and
  `open_stream`, which open them.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "m28$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-8]-*.patch
done
for lib in 2020.3.2 2020.3.2-m28compat 2020.3.2-m28fix; do
  src="$SUITE/third_party/uvm/$lib/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=link_freed_controls "+incdir+$src" -DUVM_NO_DPI \
    "$src/uvm_pkg.sv" checks/link_freed_controls.sv | grep '^UT:'
done
```

For the full suite, `$SUITE/out/a.json` and `$SUITE/out/cap-a` are the
official run and capture from the [setup](../docs/failures.md#reproduction) and
[the C0 checks](compat.md#reproduction), and `$SUITE/out/f25fix.json` the
fix-mode run of 0001 to 0025 from [PACK-SIZE](pack-size.md#reproduction). The
runners exit 1 because failures remain. The comparisons should exit 0.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "m28$mode" \
    patches/000[1-9]-*.patch patches/001[0-9]-*.patch patches/002[0-8]-*.patch
done
cd "$SUITE"
for mode in compat fix; do
  python3 tools/run_with_uvm.py --lock "out/2020.3.2-m28$mode.lock" \
    tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json "out/m28$mode.json"
done
cd "$KIRIMA_UVM"
python3 tools/full_output_uvm.py capture "$SUITE" --lock "$SUITE/out/2020.3.2-m28compat.lock" -- \
  --simulator kirimasim --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-m28compat" -j 4
python3 tools/full_output_uvm.py compare --expect-count 2729 "$SUITE/out/cap-a" "$SUITE/out/cap-m28compat"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/a.json" "$SUITE/out/m28compat.json"
expect=()
for id in $(awk -F, '$1 == "RECORD" && $2 ~ /^L(061|096|099|105|006)$/ {print $3}' docs/failures.csv); do
  expect+=(--expect-fix "$id")
done
python3 tools/compare_runs.py --expect-count 2829 "${expect[@]}" \
  "$SUITE/out/f25fix.json" "$SUITE/out/m28fix.json"
```
