# C0 checks for the compatible mode

[日本語](compat.ja.md) · [C0 plan](../docs/development-plan.md#compatible-mode-stages) · [Patches](../patches/README.md) · [Ledger](../docs/compat-ledger.csv)

The compatible mode must give the same output as the official release,
including random results, execution order and message line numbers. C0 adds
the tools that check this and shows that they detect deliberate changes.

| Tool | What it checks |
|---|---|
| [`check_lines.py`](../tools/check_lines.py) | Every SystemVerilog file keeps its line count, and each line that expands a macro containing `` `__FILE__ `` or `` `__LINE__ `` (101 macros, found transitively) keeps its number and text. [`prepare_build.py`](../tools/prepare_build.py) runs it on every build |
| [`full_output_uvm.py`](../tools/full_output_uvm.py) | Captures the whole standard output of the suite's tests with another library through the suite's `full_output.py` and `run_with_uvm.py`, then requires the same status, inputs and output for each test. Only the library directory name is normalized |
| [`compat_probe.sv`](compat_probe.sv) and [`compat_probe.py`](compat_probe.py) | A small environment prints, at 19 places in its code, the random state of the current process, the number of UVM objects created and the time. Derived classes log calls of 20 user hooks, and three processes print their wake-up order around `#0`, an event and a barrier. The script compares the whole output for several seeds |
| [`compare_source.py`](../tools/compare_source.py) | Compares two libraries after preprocessing, token by token, with five sets of DPI defines. A fix patch must not change the compatible build here |
| [`ledger.py`](../tools/ledger.py) | Lists each object creation, fork and random call in `src/` with its class and routine, and whether it lies between `get_randstate` and `set_randstate` |

## Results on 24 December 2026

We used the kirimasim 0.7.0 baseline build from M0 on macOS arm64 (SHA-256
starting with `fccb8b97`) and the pinned suite.

### Patches 0001 and 0002 in the macro form

Both patches now keep every line number. The change notice and the
`` `include `` replace existing blank or comment lines, and the corrected
expressions and statements are macros defined in `src/kirima/fix_<task>.svh`.
`check_lines.py` reports 0 problems for both modes. The earlier form, which
added lines, fails it: `uvm_field_op.svh` grew from 247 to 248 lines and
`uvm_reg_map.svh` from 2,438 to 2,453.

### Full suite

The compatible-mode build of 0001 and 0002 gave the same verdicts and reasons
as the official release on all 2,829 tests (2,314 matches, 381 failures and
134 unsupported). The fix-mode build gave the same verdicts and reasons as the
earlier form of 0001 and 0002 on all 2,829 tests (2,316 matches). Between the
two modes only the two target tests changed, both to a match. Each run used
six workers, the default seed, `UVM_NO_DPI` and 900 seconds per test.

The whole standard output of the compatible-mode build matched the official
release on all 2,517 tests that print output, after replacing only the
library directory name. The other 212 tests printed nothing in either
library. The capture leaves out the 100 tests that expect a compile error,
whose verdicts and reasons matched above. Each capture used four workers and
the default seed.

### Probe

With the default seed the probe printed 30 probe lines, 84 hook lines and 12
wake-up lines, 126 in all. Seed 73 also gave 126 and seed 1 gave 144, because
the sequence length is random. The compatible-mode build and the fix-mode build gave the same
whole output as the official release for all three seeds. The probe does not
use a multi-operation flag or a byte-enable bus, so it does not reach either fix.

### Deliberately incompatible builds

Each [control patch](controls/) keeps every line number and was built in the
compatible mode. The probe reported each one as different on all three seeds.

| Control | Change | How the probe saw it |
|---|---|---|
| [drop-object](controls/drop-object.patch) | `uvm_reg::predict` reuses one static `uvm_reg_item` instead of creating one per call | The object count at the first probe point rose from 61 to 65 because of the static initializers, and later counts and random states changed |
| [drop-pound-zero](controls/drop-pound-zero.patch) | The last process to reach a `uvm_barrier` no longer waits `#0` | The barrier wake-up order changed from b, c, a to a, b, c |
| [extra-object](controls/extra-object.patch) | `uvm_sequencer_base::wait_for_grant` creates its request twice | The object count was unchanged, because the request is not a UVM object, but the random state of the sequence changed after the first item |

The third control is detected through the random state, which kirimasim
advances on every `new`. Verilator 5.054 advances it only for classes with
constraints or that call `randomize()`, so on Verilator only the object
count and the output can show such a change. Run the probe on both.

With `--verilator`, the script builds the probe once per library with
Verilator 5.054 and runs it with `+verilator+seed+N`. It leaves out the
closing statistics lines, which hold timings, and fails a run that exits with
an error or prints no probe line. With seeds 1 and 73 the official release and
the compatible-mode build of patches 0001 to 0007 gave the same 126 lines.
With seed 1 the probe told drop-object and drop-pound-zero apart, as on
kirimasim, and printed the same output for extra-object, as expected.

## Ledger

The [ledger](../docs/compat-ledger.csv) for the official 2020.3.2 `src/` has
623 rows. Line-based scanning cannot see through every macro, so treat it as a
starting point for review, not a proof.

| Kind | In routines | Restored | In `` `define `` bodies |
|---|---:|---:|---:|
| `new` (class construction) | 276 | 14 | 9 |
| `super.new` | 202 | 0 | 11 |
| `new[...]` (dynamic array) | 15 | 0 | 10 |
| `fork` | 28 | 0 | 1 |
| Random call | 19 | 0 | 2 |
| `get_randstate` or `set_randstate` | 35 | | |

The 14 restored constructions are in the configuration database, the
resource pool, links, recorders, transaction streams, report messages and
the default transaction database. Creating or removing an object anywhere
else changes the random state of the calling process on kirimasim.

## Reproduction

Use the [suite setup](../docs/failures.md#reproduction) and set `KIRIMASIM`
to an absolute path. Start in the repository root. Skip builds that exist.

```sh
for mode in compat fix; do
  python3 tools/prepare_build.py --mode "$mode" "$SUITE" "c0$mode" \
    patches/0001-field-op-flags.patch patches/0002-field-write-mask.patch
done
for c in drop-object drop-pound-zero extra-object; do
  python3 tools/prepare_build.py "$SUITE" "ctl-$c" "checks/controls/$c.patch"
done
L="$SUITE/third_party/uvm"
python3 checks/compat_probe.py "$L/2020.3.2" "$L/2020.3.2-c0compat" "$L/2020.3.2-c0fix" \
  "$L/2020.3.2-ctl-drop-object" "$L/2020.3.2-ctl-drop-pound-zero" \
  "$L/2020.3.2-ctl-extra-object" --kirimasim "$KIRIMASIM"
python3 tools/ledger.py "$L/2020.3.2" --csv out/compat-ledger.csv
```

The probe script exits 1 because the controls differ. Every library except
the controls should be `identical`. To run the probe on Verilator, replace
`--kirimasim "$KIRIMASIM"` with `--verilator verilator`; extra-object is then
`identical` as well.

For the full suite, `$SUITE/out/a.json` is the official run from the
[setup](../docs/failures.md#reproduction), and `$SUITE/out/old.json` a run
with the [earlier patches](https://github.com/kurochan001/kirima-uvm/tree/c30fd19/patches).
The runners exit 1 because failures remain. The comparisons should exit 0.

```sh
cd "$SUITE"
for mode in compat fix; do
  python3 tools/run_with_uvm.py --lock "out/2020.3.2-c0$mode.lock" \
    tools/run_kirimasim.py --kirimasim "$KIRIMASIM" -j 6 --timeout 900 --json "out/c0$mode.json"
done
cd "$KIRIMA_UVM"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/a.json" "$SUITE/out/c0compat.json"
python3 tools/compare_runs.py --identical --expect-count 2829 "$SUITE/out/old.json" "$SUITE/out/c0fix.json"
```

To compare the whole output, capture both libraries and compare the captures.

```sh
python3 tools/full_output_uvm.py capture "$SUITE" -- --simulator kirimasim \
  --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-a" -j 4
python3 tools/full_output_uvm.py capture "$SUITE" --lock "$SUITE/out/2020.3.2-c0compat.lock" -- \
  --simulator kirimasim --kirimasim "$KIRIMASIM" --output "$SUITE/out/cap-c0compat" -j 4
python3 tools/full_output_uvm.py compare --expect-count 2729 "$SUITE/out/cap-a" "$SUITE/out/cap-c0compat"
```
