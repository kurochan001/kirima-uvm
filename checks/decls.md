# M3 BUILD DECLS — six declarations of the standard

[日本語](decls.ja.md) · [Patch 0012](../patches/0012-standard-declarations.patch) · [C0 checks](compat.md) · [Plan](../docs/development-plan.md#fix-mode-stages)

## What changed

UVM 2020.3.2 leaves out or declares differently six items of IEEE
1800.2-2020, so code written to the standard does not compile:

| Group | Clause | Standard | UVM 2020.3.2 |
|---|---|---|---|
| L087 | 5.6.2.2 | `uvm_time::set_default_time_resolution` | Named `set_time_resolution` |
| L068 | 5.6.2.7 | The `secs` argument of `uvm_time::decr` defaults to `1.0e-9`, as for `incr` | No default |
| L015 | 6.6.3.10 | `uvm_report_catcher::get_report_message` returns the message being caught | Missing |
| L121 | 18.6.7.10 | `uvm_mem::backdoor_read` is a public task | Protected |
| L146 | B.6.3 | `` `UVM_PACKER_MIN_BITS `` defaults to 32768 | Not defined |
| L022 | C.3.2.3.10 | `uvm_resource_db::get_highest_precedence` | Only in `uvm_resource` |

In the fix mode, [0012](../patches/0012-standard-declarations.patch) declares
each item as the standard does. The new methods call the official ones, and
the official names stay. The default packer of the official release already
holds 32768 bits, so only the macro is added. Without the macro the official
code is compiled and each line keeps its number.

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build on macOS arm64 (SHA-256 starting
with `fccb8b97`), the default seed and `UVM_NO_DPI`.

The 10 tests of the six groups fail to compile with the official release and
the compatible-mode build. With `KIRIMA_UVM_FIX_ALL` or `KIRIMA_UVM_FIX_DECLS`,
all 10 matched their expected output. No other suite test overrides
`backdoor_read` or declares one of the new methods.

[`decls_controls.sv`](decls_controls.sv) uses the declarations of the
standard when it is built without a define, and the official declaration
that does the same work when it is built with `-DDECLS_OFFICIAL`. The
official release and the compatible-mode build with the define, and the
fix-mode build both ways, printed the same lines:

| Step | Result |
|---|---|
| Set the default resolution to 1 fs, add 5.0004 ns and take away 2 ns without `secs` | 3.0004 ns |
| Change the message through `get_report_message` in a catcher | The catcher's own accessors see the change |
| Read a memory through `backdoor_read` without DPI | `UVM_NOT_OK`, with two errors |
| `` `UVM_PACKER_MIN_BITS `` and a packer filled with that many bits | 32768, and 32768 bits packed |
| The highest of two resources with precedence 5 and 7 | The one with 7 |

Each of four mutations changed the output: when
`set_default_time_resolution` did nothing, the time was 3.0000 ns; with a
default of `1.0e-12` for `secs`, it was 4.9984 ns; when `get_report_message`
returned the original copy, the control stopped on a null handle; and when
`get_highest_precedence` returned the first resource, it returned the one
with 5.

Verilator 5.054 built the controls with the official release and the define,
and with the fix-mode build without it. Both printed the same lines as
kirimasim, except that the read without DPI reported one error instead of
two. The two builds agree on each simulator.

### Full suite

On the full suite, with four workers, the default seed, `UVM_NO_DPI` and 900
seconds per test, the compatible-mode build of 0001 to 0012 gave the same
verdicts and reasons as the official release on all 2,829 tests, and the same
whole output on all 2,517 tests that print output. Compared with the fix-mode
build of 0001 to 0010 from [SEQ-API](seq-api.md#full-suite), the fix-mode
build of 0001 to 0012 made the 15 BUILD tests of
[ACTIVE-POLICY](active-policy.md) and DECLS match and changed nothing else.
It had 2,397 matches, 284 failures and 148 unsupported.

## Limits

- A class derived from `uvm_mem` that overrides `backdoor_read` as
  protected may no longer compile in the fix mode, depending on the
  simulator. No suite test does this.
- A class that already declares one of the new methods with another
  signature no longer compiles in the fix mode.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "r12$mode" \
    patches/000[1-9]-*.patch patches/001[0-2]-*.patch
done
for run in 2020.3.2:-DDECLS_OFFICIAL 2020.3.2-r12compat:-DDECLS_OFFICIAL \
    2020.3.2-r12fix:-DDECLS_OFFICIAL 2020.3.2-r12fix:-DNONE; do
  src="$SUITE/third_party/uvm/${run%%:*}/src"
  "$KIRIMASIM" --timescale=1ns/1ps --top=decls_controls "+incdir+$src" -DUVM_NO_DPI \
    "${run#*:}" "$src/uvm_pkg.sv" checks/decls_controls.sv | grep '^UT:'
done
```

For the full suite, `$SUITE/out/a.json` and `$SUITE/out/cap-a` are the
official run and capture from the [setup](../docs/failures.md#reproduction) and
[the C0 checks](compat.md#reproduction), and `$SUITE/out/p10fix.json` the
fix-mode run of 0001 to 0010 from [SEQ-API](seq-api.md#reproduction). The
runners exit 1 because failures remain. The comparisons should exit 0.

```sh
cd "$SUITE"
for mode in compat fix; do
  python3 tools/run_with_uvm.py --lock "out/2020.3.2-r12$mode.lock" \
    tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 4 --timeout 900 --json "out/r12$mode.json"
done
cd "$KIRIMA_UVM"
python3 tools/full_output_uvm.py capture "$SUITE" --lock "$SUITE/out/2020.3.2-r12compat.lock" -- \
  --simulator kirimasim --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-r12compat" -j 4
python3 tools/full_output_uvm.py compare --expect-count 2729 "$SUITE/out/cap-a" "$SUITE/out/cap-r12compat"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/a.json" "$SUITE/out/r12compat.json"
expect=()
for id in $(awk -F, '$1 == "BUILD" && $2 ~ /^L(008|015|022|068|087|121|146)$/ {print $3}' docs/failures.csv); do
  expect+=(--expect-fix "$id")
done
python3 tools/compare_runs.py --expect-count 2829 "${expect[@]}" \
  "$SUITE/out/p10fix.json" "$SUITE/out/r12fix.json"
```
